codeunit 50107 "I4C Rel-Item Cutting Using Asm"
{
    procedure ProcessCuttingOrders(SessionId: Guid; var SupplyRec: Record "I4C Supply")
    var
        TotalQty: Decimal;
        AsmHeader: Record "Assembly Header";
    begin

        TotalQty := GetTotalOutputQty(SessionId);

        if TotalQty = 0 then
            Error(NoOutputLengthsError, SessionId);

        AsmHeader := CreateAssemblyHeader(SessionId, SupplyRec);

        CreateAssemblyLine(AsmHeader, SessionId, SupplyRec);

        CreateReservationForAssemblyHeaderLengths(AsmHeader);

        Message(CuttingOrderCreatedMsg, AsmHeader."No.");
    end;

    local procedure GetTotalOutputQty(SessionId: Guid): Decimal
    var
        RelItemOutput: Record "I4C Related Item Output";
        TotalQty: Decimal;
    begin
        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if RelItemOutput.FindSet() then
            repeat
                TotalQty += RelItemOutput."Cut Length";
            until RelItemOutput.Next() = 0;

        exit(TotalQty);
    end;

    local procedure CreateAssemblyHeader(SessionId: Guid; var SupplyRec: Record "I4C Supply"): Record "Assembly Header"
    var
        AsmHeader: Record "Assembly Header";
        RelItemOutput: Record "I4C Related Item Output";
    begin
        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);
        RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            repeat
                if IsNullGuid(AsmHeader.SystemId) then begin
                    AsmHeader.Init();
                    AsmHeader."No." := ''; // Let No. Series assign
                    AsmHeader."Document Type" := AsmHeader."Document Type"::Order;
                    AsmHeader.Validate("Starting Date", WorkDate());
                    AsmHeader.Validate("Item No.", RelItemOutput."Item No.");
                    AsmHeader.Validate("Location Code", RelItemOutput."Location Code");
                    AsmHeader.Validate("I4C Is Cutting Order", true);
                    AsmHeader.Validate("I4C Reference Type", GetReferenceType(RelItemOutput));
                    AsmHeader.Validate("I4C Reference Number", GetReferenceNumber(RelItemOutput));

                    AsmHeader.Validate("I4C Num Of Lengths", 1);
                    AsmHeader.Validate("I4C Length", RelItemOutput."Cut Length");

                    AsmHeader.Insert(true);
                end
                else begin
                    AsmHeader.Validate("I4C Num Of Lengths", 1);
                    AsmHeader.Validate("I4C Length", RelItemOutput."Cut Length");

                    AsmHeader.Modify(true);

                end;
                UpdateLotNoAndToleranceAndRememberEntryNoMapping(RelItemOutput, AsmHeader);

            until RelItemOutput.Next() = 0;

        exit(AsmHeader);
    end;

    local procedure CreateAssemblyLine(AsmHeader: Record "Assembly Header"; SessionId: Guid; var SupplyRec: Record "I4C Supply")
    var
        AsmLine: Record "Assembly Line";
        RelItemOutput: Record "I4C Related Item Output";
        LengthRec: Record "I4C Lengths";
        BomReservation: Codeunit "I4C Bom reservation";
    begin

        if IsNullGuid(AsmHeader.SystemId) then
            exit;

        // Create line for this parent lot
        AsmLine.Init();
        AsmLine."Document No." := AsmHeader."No.";
        AsmLine."Document Type" := AsmHeader."Document Type";
        AsmLine."Line No." := 10000;
        AsmLine.Type := "BOM Component Type"::Item;
        AsmLine.Validate("No.", SupplyRec."Item No.");
        AsmLine.Validate("Location Code", AsmHeader."Location Code");
        AsmLine.Validate("Quantity per", 1);

        AsmLine.Insert(true);

        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);
        RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            repeat
                if LengthRec.Get(RelItemOutput."Length Entry No.") then begin
                    // if GetItemLedgerEntry(SupplyRec) then begin
                    BomReservation.CreateReservationEntryForAssemblyLineUsingSupplyRec(SupplyRec, AsmLine, LengthRec."Length Actual");
                    // end;
                end;
            until RelItemOutput.Next() = 0;
    end;

    procedure GetItemLedgerEntry(var SupplyRec: record "I4C Supply"): boolean
    begin
        if SupplyRec."Source Type" = Database::"Item Ledger Entry" then begin
            if ItemLedgerEntry.Get(SupplyRec."Source Ref. No.") then
                exit(true);
        end;
        exit(false);
    end;

    local procedure UpdateLotNoAndToleranceAndRememberEntryNoMapping(RelItemOutput: Record "I4C Related Item Output"; AsmHeader: Record "Assembly Header")
    var
        AsmLengths: Record "I4C Lengths";
        ReservEntryRec: Record "Reservation Entry";
        LastEntryNo: Integer;
        DemandLength: Record "I4C Lengths";
    begin
        AsmLengths.Reset();
        AsmLengths.SetRange("Source SystemId", AsmHeader.SystemId);
        AsmLengths.SetRange("Source Type", Database::"Assembly Header");
        AsmLengths.SetCurrentKey("Entry No.");

        if AsmLengths.FindLast() then begin
            LastEntryNo := AsmLengths."Entry No.";

            AsmLengths.Validate("Lot No.", RelItemOutput."Output Lot No.");

            if DemandLength.Get(RelItemOutput."Length Entry No.") then begin
                AsmLengths.Validate("Tolerance Type", DemandLength."Tolerance Type");
                AsmLengths.Validate("Under Delivery", DemandLength."Under Delivery");
                AsmLengths.Validate("Over Delivery", DemandLength."Over Delivery");
            end;

            AsmLengths.Modify(true);
        end;

        if not (LastEntryNo = 0) then begin
            if DictNewEntryToLenEntry.ContainsKey(LastEntryNo) then
                DictNewEntryToLenEntry.Set(LastEntryNo, RelItemOutput."Length Entry No.")
            else
                DictNewEntryToLenEntry.Add(LastEntryNo, RelItemOutput."Length Entry No.");
        end;
    end;

    local procedure CreateReservationForAssemblyHeaderLengths(AsmHeader: Record "Assembly Header")
    var
        AsmLengths: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
        EntryNo: Integer;
        DemandLength: Record "I4C Lengths";
    begin
        AsmLengths.Reset();
        AsmLengths.SetRange("Source Type", Database::"Assembly Header");
        AsmLengths.SetRange("Source SystemId", AsmHeader.SystemId);

        if AsmLengths.FindSet() then
            repeat
                DictNewEntryToLenEntry.Get(AsmLengths."Entry No.", EntryNo);

                if DemandLength.Get(EntryNo) then begin
                    LengthReservation.ReserveLengthFromAssemblyHeader(DemandLength, AsmHeader, AsmLengths."Lot No.");
                end;

            until AsmLengths.Next() = 0;
    end;

    local procedure GetReferenceType(var RelItemOutput: Record "I4C Related Item Output"): Integer
    var
        SourceLength: Record "I4C Lengths";
    begin
        if SourceLength.Get(RelItemOutput."Length Entry No.") then begin
            exit(SourceLength."Source Type");
        end;
    end;

    local procedure GetReferenceNumber(var RelItemOutput: Record "I4C Related Item Output"): Code[20]
    var
        SourceLength: Record "I4C Lengths";
    begin
        if SourceLength.Get(RelItemOutput."Length Entry No.") then begin
            exit(SourceLength."Source ID");
        end;
    end;

    var
        ItemLedgerEntry: Record "Item Ledger Entry";
        DictNewEntryToLenEntry: Dictionary of [Integer, Integer];
        NoOutputLengthsError: Label 'No output lengths found for session %1.';
        CuttingOrderCreatedMsg: Label 'Cutting order created successfully %1';
}