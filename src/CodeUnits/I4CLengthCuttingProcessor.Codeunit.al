codeunit 50115 "I4C Length Cutting Processor"
{
    // =======================
    // PUBLIC ENTRY POINTS
    // =======================
    procedure GetNewLotForLength(
        var ItemNo: Code[20];
        var LotNo: Code[50]
    ): Code[50]
    var
        LotCounter: Integer;
        BaseLotNo: Code[50];
        NewLotNo: Code[50];
    begin
        // Base lot number without suffix
        BaseLotNo := LotNo;
        LotCounter := 1;

        repeat
            // Format: BaseLotNo-001, BaseLotNo-002, ...
            NewLotNo := BaseLotNo + '-' + Format(LotCounter).PadLeft(3, '0');

            if not IsLotUsed(ItemNo, NewLotNo) then
                exit(NewLotNo); // Return as soon as unused lot found

            LotCounter += 1;
        until LotCounter > 999;

        Error(CannotFindNewLotForCutting, BaseLotNo);
    end;

    procedure IsLotUsed(
        ItemNo: Code[20];
        LotNo: Code[50]): Boolean
    begin
        exit(IsLotUsedInItemLedgerEntry(ItemNo, LotNo)
            or IsLotUsedInReservationEntry(ItemNo, LotNo)
            or IsLotUsedInLenCuttingOutputLen(ItemNo, LotNo)
            or IsLotUsedInRelatedItemCuttingOutput(ItemNo, LotNo)
            or DictLenToNewLot.Values.Contains(LotNo));
    end;

    procedure ProcessCuttingFromLengths(var Lengths: Record "I4C Lengths")
    var
        ReClassJnlLine: Record "Item Journal Line";
        ItemJnlBatch: Record "Item Journal Batch";
        JournalName: Code[20];
        LineNo: Integer;
        JournalTemplateName: Code[10];
        ItemJnlPost: Codeunit "Item Jnl.-Post Batch";
        NewLotNo: Code[50];
    begin
        JournalName := 'DEFAULT';
        JournalTemplateName := GetJournalTemplateName();
        EnsureJournalBatch(JournalTemplateName, JournalName, ItemJnlBatch);

        LineNo := GetNewLineNoForJournalLine();
        Clear(DictLenToNewLot);
        Clear(DictOldLotsWithItems);

        if Lengths.FindSet() then
            repeat
                if not Lengths."Is Cutting Required" then
                    continue;

                // If your UI doesn’t supply a pre-chosen new lot, we generate it
                NewLotNo := GetNewLotForLength(Lengths."Item No.", Lengths."Lot No.");

                ProcessOneLength(
                    Lengths,
                    NewLotNo,
                    JournalTemplateName,
                    JournalName,
                    ReClassJnlLine,
                    LineNo);
            until Lengths.Next() = 0;

        // Post the journal, then re-reserve and recalc flags
        FilterReClassJnlLineAndPostItemJnl(JournalName, JournalTemplateName);
        ReReserve(DictLenToNewLot);
        ReCalculateIsCuttingRequired(DictOldLotsWithItems);

        Message(CuttingProcessedSuccessfully);
    end;

    local procedure FilterReClassJnlLineAndPostItemJnl(
        JournalName: Code[20];
        JournalTemplateName: Code[10]
    )
    var
        ReClassJnlLine: Record "Item Journal Line";
        LineFilter: Text;
        LineNo: Integer;
        ItemJnlPost: Codeunit "Item Jnl.-Post Batch";
    begin
        LineFilter := '';
        foreach LineNo in ReclassJnlLineNoList do begin
            if LineFilter <> '' then
                LineFilter += '|';
            LineFilter += Format(LineNo);
        end;

        if LineFilter <> '' then begin
            ReClassJnlLine.SetRange("Journal Template Name", JournalTemplateName);
            ReClassJnlLine.SetRange("Entry Type", ReClassJnlLine."Entry Type"::Transfer);
            ReClassJnlLine.SetRange("Journal Batch Name", JournalName);
            ReClassJnlLine.SetFilter("Line No.", LineFilter);

            if ReClassJnlLine.FindSet(true) then
                ItemJnlPost.Run(ReClassJnlLine);
        end;
    end;

    /// New: called by the Cutting Workbench. Processes only selected child rows for the Session.
    procedure ProcessCuttingFromLenCuttingSession(SessionId: Guid)
    var
        Cut: Record "I4C Len Cutting Output Len";
        ReClassJnlLine: Record "Item Journal Line";
        ItemJnlBatch: Record "Item Journal Batch";
        JournalName: Code[20];
        LineNo: Integer;
        JournalTemplateName: Code[10];
        ItemJnlPost: Codeunit "Item Jnl.-Post Batch";
        LengthRec: Record "I4C Lengths";
        NewLotNo: Code[50];
    begin
        JournalName := 'DEFAULT';
        JournalTemplateName := GetJournalTemplateName();
        EnsureJournalBatch(JournalTemplateName, JournalName, ItemJnlBatch);

        LineNo := GetNewLineNoForJournalLine();
        Clear(DictLenToNewLot);
        Clear(DictOldLotsWithItems);

        // Take only selected child rows in this session
        Cut.Reset();
        Cut.SetRange("Session Id", SessionId);
        Cut.SetRange(Selected, true);

        if Cut.FindSet() then
            repeat
                // Get original Length record
                if not LengthRec.Get(Cut."Length Entry No.") then
                    continue;

                if not LengthRec."Is Cutting Required" then
                    continue;

                // Prefer user-entered new lot from child grid; if empty, generate one
                if Cut."Output Lot No." <> '' then
                    NewLotNo := Cut."Output Lot No."
                else
                    NewLotNo := GetNewLotForLength(LengthRec."Item No.", LengthRec."Lot No.");

                ProcessOneLength(
                    LengthRec,
                    NewLotNo,
                    JournalTemplateName,
                    JournalName,
                    ReClassJnlLine,
                    LineNo);
            until Cut.Next() = 0;

        // Post the journal, then re-reserve and recalc flags
        ItemJnlPost.Run(ReClassJnlLine);
        ReReserve(DictLenToNewLot);
        ReCalculateIsCuttingRequired(DictOldLotsWithItems);

        Message(CuttingProcessedSuccessfully);
    end;


    // =======================
    // CORE PIPELINE (shared)
    // =======================

    /// One-stop per-length processing: insert reclass line, bind tracking (old->new lot), remember maps, unreserve.
    local procedure ProcessOneLength(
        var LengthRec: Record "I4C Lengths";
        NewLotNo: Code[50];
        JournalTemplateName: Code[10];
        JournalName: Code[20];
        var ReClassJnlLine: Record "Item Journal Line";
        var LineNo: Integer)
    begin
        PrepareAndInsertReclassLine(LengthRec, JournalTemplateName, JournalName, ReClassJnlLine, LineNo);

        // Bind old lot -> new lot via reservation entry for the journal line (prospect)
        CreateReservationEntry(ReClassJnlLine, LengthRec."Lot No.", NewLotNo);

        // Bookkeeping for post-steps
        RememberNewLotMapping(LengthRec, NewLotNo);
        TrackOldLot(LengthRec);

        // Unreserve the original length (your existing behavior)
        LengthReservation.CancelReservation(LengthRec,false);
    end;


    /// Insert one Item Reclassification Journal line for cutting (same as your original approach).
    local procedure PrepareAndInsertReclassLine(
        var LengthRec: Record "I4C Lengths";
        JournalTemplateName: Code[10];
        JournalName: Code[20];
        var ReClassJnlLine: Record "Item Journal Line";
        var LineNo: Integer)
    begin
        Clear(ReClassJnlLine);

        ReClassJnlLine.Init();
        ReClassJnlLine."Journal Template Name" := JournalTemplateName;
        ReClassJnlLine."Journal Batch Name" := JournalName;
        ReClassJnlLine."Line No." := LineNo;
        ReClassJnlLine."Entry Type" := ReClassJnlLine."Entry Type"::Transfer;
        ReClassJnlLine."Posting Date" := Today;
        ReClassJnlLine."Document No." := 'Cutting';
        ReClassJnlLine.Validate("Item No.", LengthRec."Item No.");
        ReClassJnlLine.Validate("Location Code", LengthRec.GetLocationCode());

        // Quantity = actual length to transfer (positive). Tracking will carry old/new lot binding.
        ReClassJnlLine.Validate("Quantity", Abs(LengthRec."Length Actual"));

        ReClassJnlLineNoList.Add(LineNo);
        ReClassJnlLine.Insert(true);
        LineNo += 10000;
    end;


    /// Track which old lots per item to re-check cutting requirement after re-reserve.
    local procedure TrackOldLot(var LengthRec: Record "I4C Lengths")
    var
        Lots: List of [Code[50]];
    begin
        if DictOldLotsWithItems.ContainsKey(LengthRec."Item No.") then begin
            DictOldLotsWithItems.Get(LengthRec."Item No.", Lots);
            if not Lots.Contains(LengthRec."Lot No.") then begin
                Lots.Add(LengthRec."Lot No.");
                DictOldLotsWithItems.Set(LengthRec."Item No.", Lots);
            end;
        end else begin
            clear(Lots);
            Lots.Add(LengthRec."Lot No.");
            DictOldLotsWithItems.Add(LengthRec."Item No.", Lots);
        end;
    end;


    /// Remember mapping: Length Entry No. -> New Lot No. (used to re-reserve after posting).
    local procedure RememberNewLotMapping(var LengthRec: Record "I4C Lengths"; NewLotNo: Code[50])
    begin
        // If duplicates are possible, use Set() after checking ContainsKey.
        if DictLenToNewLot.ContainsKey(LengthRec."Entry No.") then
            DictLenToNewLot.Set(LengthRec."Entry No.", NewLotNo)
        else
            DictLenToNewLot.Add(LengthRec."Entry No.", NewLotNo);
    end;


    // =======================
    // EXISTING POST STEPS
    // =======================

    procedure ReReserve(DictOfLengthsAndNewLots: Dictionary of [Integer, Code[50]])
    var
        Item: Record Item;
        ItemLedgerEntry: Record "Item Ledger Entry";
        LengthEntryNo: Integer;
        LengthRec: Record "I4C Lengths";
        LotNo: Code[50];
    begin
        foreach LengthEntryNo in DictOfLengthsAndNewLots.Keys do begin
            DictOfLengthsAndNewLots.Get(LengthEntryNo, LotNo);

            if LengthRec.Get(LengthEntryNo) then begin

                Item.Get(LengthRec."Item No.");
                ItemLedgerEntry.FindLinesWithItemToPlan(Item, false);
                ItemLedgerEntry.SetFilter("Remaining Quantity", '=%1', LengthRec.GetLengthActualInBaseUnits());
                ItemLedgerEntry.SetFilter("Location Code", LengthRec.GetLocationCode());
                ItemLedgerEntry.SetFilter("Lot No.", LotNo);

                if ItemLedgerEntry.FindFirst() then
                    LengthReservation.ReserveLengthFromItemLedgerEntry(LengthRec, ItemLedgerEntry);
            end;
        end;
    end;


    procedure ReCalculateIsCuttingRequired(DictOfOldLotsWithItems: Dictionary of [Code[20], List of [Code[50]]])
    var
        Lots: List of [Code[50]];
        LengthRec: Record "I4C Lengths";
        ItemNo: Code[20];
        LotNo: Code[50];
    begin
        foreach ItemNo in DictOfOldLotsWithItems.Keys do begin
            DictOfOldLotsWithItems.Get(ItemNo, Lots);

            foreach LotNo in Lots do begin
                LengthRec.Reset();
                LengthRec.SetFilter("Item No.", ItemNo);
                LengthRec.SetFilter("Lot No.", LotNo);
                LengthRec.SetRange("Is Cutting Required", true);

                if LengthRec.FindSet() then
                    repeat
                        LengthRec."Is Cutting Required" := LengthRec.IsCuttingRequired();
                        LengthRec.Modify(true);
                    until LengthRec.Next() = 0;
            end;
        end;
    end;


    // =======================
    // RESERVATION BINDING (unchanged behavior)
    // =======================

    local procedure CreateReservationEntry(
        ReClassJnlLine: Record "Item Journal Line";
        LotNo: Code[50];
        NewLotNo: Code[50])
    var
        TempReservationEntry: Record "Reservation Entry" temporary;
        TempTrackingSpecification: Record "Tracking Specification" temporary;
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        TempReservationEntry."Lot No." := LotNo;
        TempReservationEntry."Serial No." := '';

        TempTrackingSpecification."New Lot No." := NewLotNo;

        CreateReservEntry.CreateReservEntryFor(
            DATABASE::"Item Journal Line",
            ReClassJnlLine."Entry Type".AsInteger(),
            ReClassJnlLine."Journal Template Name",
            ReClassJnlLine."Journal Batch Name",
            0,
            ReClassJnlLine."Line No.",
            ReClassJnlLine."Qty. per Unit of Measure",
            ReClassJnlLine.Quantity,
            ReClassJnlLine."Quantity (Base)",
            TempReservationEntry);

        CreateReservEntry.SetNewTrackingFromNewTrackingSpecification(TempTrackingSpecification);

        // Prospect against the journal line to carry tracking change (old lot -> new lot)
        CreateReservEntry.CreateEntry(
            ReClassJnlLine."Item No.",
            ReClassJnlLine."Variant Code",
            ReClassJnlLine."Location Code",
            '', 0D, 0D, 0,
            "Reservation Status"::Prospect);
    end;


    // =======================
    // JOURNAL UTILITIES
    // =======================

    local procedure EnsureJournalBatch(JournalTemplateName: Code[10]; JournalName: Code[20]; var ItemJnlBatch: Record "Item Journal Batch")
    begin
        if not ItemJnlBatch.Get(JournalTemplateName, JournalName) then
            Error('ReClass journal batch %1 not found.', JournalName);
    end;


    local procedure GetNewLineNoForJournalLine(): Integer
    var
        ItemJnlLine: Record "Item Journal Line";
        NewLineNo: Integer;
    begin
        ItemJnlLine.Reset();
        ItemJnlLine.SetRange("Journal Template Name", GetJournalTemplateName());
        ItemJnlLine.SetRange("Journal Batch Name", 'DEFAULT');

        ItemJnlLine.SetCurrentKey("Journal Template Name", "Journal Batch Name", "Line No.");
        ItemJnlLine.Ascending(false);

        if ItemJnlLine.FindFirst() then
            NewLineNo := ItemJnlLine."Line No." + 10000
        else
            NewLineNo := 10000;

        exit(NewLineNo);
    end;

    local procedure IsLotUsedInReservationEntry(
        ItemNo: Code[20];
        LotNo: Code[50]): Boolean
    var
        ReservEntry: Record "Reservation Entry";
    begin
        Clear(ReservEntry);
        ReservEntry.SetRange("Item No.", ItemNo);
        ReservEntry.SetRange("Lot No.", LotNo);

        if ReservEntry.FindFirst() then
            exit(true); // Lot is assigned in some open document

        exit(false); // Lot is not assigned
    end;

    local procedure IsLotUsedInLenCuttingOutputLen(
        ItemNo: Code[20];
        LotNo: Code[50]): Boolean
    var
        LenCuttingOutputLen: Record "I4C Len Cutting Output Len";
    begin
        Clear(LenCuttingOutputLen);
        LenCuttingOutputLen.SetRange("Item No.", ItemNo);
        LenCuttingOutputLen.SetRange("Output Lot No.", LotNo);

        if LenCuttingOutputLen.FindFirst() then
            exit(true); // Lot is assigned in some open document

        exit(false); // Lot is not assigned
    end;

    local procedure IsLotUsedInRelatedItemCuttingOutput(
        ItemNo: Code[20];
        LotNo: Code[50]): Boolean
    var
        RelatedItemOutput: Record "I4C Related Item Output";
    begin
        Clear(RelatedItemOutput);
        RelatedItemOutput.SetRange("Item No.", ItemNo);
        RelatedItemOutput.SetRange("Output Lot No.", LotNo);

        if RelatedItemOutput.FindFirst() then
            exit(true); // Lot is assigned in some open document

        exit(false); // Lot is not assigned
    end;

    local procedure IsLotUsedInItemLedgerEntry(
        ItemNo: Code[20];
        LotNo: Code[50]): Boolean
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin
        Clear(ItemLedgerEntry);
        ItemLedgerEntry.SetRange("Item No.", ItemNo);
        ItemLedgerEntry.SetRange("Lot No.", LotNo);

        if ItemLedgerEntry.FindFirst() then
            exit(true); // Lot is assigned in some open document

        exit(false); // Lot is not assigned
    end;


    local procedure GetJournalTemplateName(): Code[10]
    var
        ItemJnlTemplate: Record "Item Journal Template";
    begin
        ItemJnlTemplate.Reset();
        ItemJnlTemplate.SetRange("Page ID", PAGE::"Item Reclass. Journal");
        ItemJnlTemplate.SetRange(Recurring, false);
        ItemJnlTemplate.SetRange(Type, 1);

        if ItemJnlTemplate.FindFirst() then
            exit(ItemJnlTemplate.Name);

        Error(TemplateNOtDefined);
    end;


    // =======================
    // LABELS & DEPENDENCIES
    // =======================

    var
        CannotFindNewLotForCutting: Label 'Unable to find an available lot number based on %1. All suffixes from -001 to -999 are already used.';
        TemplateNOtDefined: Label 'Could not proceed with cutting. Item Reclassification Journal is not defined';
        CuttingProcessedSuccessfully: Label 'Cutting processed successfully';
        LengthReservation: Codeunit "I4C Length Reservation";

        DictLenToNewLot: Dictionary of [Integer, Code[50]];
        DictOldLotsWithItems: Dictionary of [Code[20], List of [Code[50]]];
        ReClassJnlLineNoList: List of [Integer];
}
