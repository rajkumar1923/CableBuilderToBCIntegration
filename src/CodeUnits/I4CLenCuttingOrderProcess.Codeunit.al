codeunit 50127 "I4C Len Cutting Order Process"
{
    procedure ProcessCuttingOrders(SessionId: Guid)
    var
        InputRec: Record "I4C Len Cutting Input Len";
        TotalQty: Decimal;
        AsmHeader: Record "Assembly Header";
    begin

        TotalQty := GetTotalOutputQty(SessionId);

        if TotalQty = 0 then
            Error(NoOutputLengthsError, SessionId);

        AsmHeader := CreateAssemblyHeader(SessionId);

        CreateAssemblyLine(AsmHeader, SessionId);

        CreateReservationForAssemblyHeaderLengths(AsmHeader);

        Message(CuttingOrderCreatedMsg, AsmHeader."No.");
    end;

    local procedure GetTotalOutputQty(SessionId: Guid): Decimal
    var
        OutputLen: Record "I4C Len Cutting Output Len";
        TotalQty: Decimal;
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange(Selected, true);
        if OutputLen.FindSet() then
            repeat
                TotalQty += OutputLen."Cut Length";
            until OutputLen.Next() = 0;
        exit(TotalQty);
    end;

    local procedure CreateAssemblyHeader(SessionId: Guid): Record "Assembly Header"
    var
        AsmHeader: Record "Assembly Header";
        OutputLen: Record "I4C Len Cutting Output Len";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange(Selected, true);
        if OutputLen.FindSet() then
            repeat
                if IsNullGuid(AsmHeader.SystemId) then begin
                    AsmHeader.Init();
                    AsmHeader."No." := ''; // Let No. Series assign
                    AsmHeader."Document Type" := AsmHeader."Document Type"::Order;
                    AsmHeader.Validate("Starting Date", WorkDate());
                    AsmHeader.Validate("Item No.", OutputLen."Item No.");
                    AsmHeader.Validate("I4C Num Of Lengths", 1);
                    AsmHeader.Validate("I4C Length", OutputLen."Cut Length");
                    AsmHeader.Validate("Location Code", OutputLen."Location Code");
                    AsmHeader.Validate("I4C Is Cutting Order", true);
                    AsmHeader.Validate("I4C Reference Type", GetReferenceType(OutputLen));
                    AsmHeader.Validate("I4C Reference Number", GetReferenceNumber(OutputLen));

                    AsmHeader.Insert(true);
                end
                else begin
                    AsmHeader.Validate("I4C Num Of Lengths", 1);
                    AsmHeader.Validate("I4C Length", OutputLen."Cut Length");

                    AsmHeader.Modify(true);

                end;
                UpdateLotNoAndToleranceAndRememberEntryNoMapping(OutputLen, AsmHeader);

            until OutputLen.Next() = 0;

        exit(AsmHeader);
    end;

    local procedure CreateAssemblyLine(AsmHeader: Record "Assembly Header"; SessionId: Guid)
    var
        AsmLine: Record "Assembly Line";
        OutputRec: Record "I4C Len Cutting Output Len";
        LengthRec: Record "I4C Lengths";
        BomReservation: Codeunit "I4C Bom reservation";
        LengthReservation: Codeunit "I4C Length Reservation";
        ReservationTbl: Record "Reservation Entry";

    begin

        if IsNullGuid(AsmHeader.SystemId) then
            exit;

        // Create line for this parent lot
        AsmLine.Init();
        AsmLine."Document No." := AsmHeader."No.";
        AsmLine."Document Type" := AsmHeader."Document Type";
        AsmLine."Line No." := 10000;
        AsmLine.Type := "BOM Component Type"::Item;
        AsmLine.Validate("No.", AsmHeader."Item No.");
        AsmLine.Validate("Location Code", AsmHeader."Location Code");
        AsmLine.Validate("Quantity per", 1);

        AsmLine.Insert(true);

        OutputRec.Reset();
        OutputRec.SetRange("Session Id", SessionId);
        OutputRec.SetRange(Selected, true);
        if OutputRec.FindSet() then
            repeat
                if LengthRec.get(OutputRec."Length Entry No.") then begin
                    if GetReservedItemLedger(LengthRec) then begin
                        LengthReservation.CancelReservation(LengthRec, false);
                        BomReservation.CreateReservationEntryForAssemblyLine(ItemLedgerEntry, AsmLine, LengthRec."Length Actual");

                    end;
                end;
            until OutputRec.Next() = 0;
    end;

    procedure GetReservedItemLedger(
        var length: record "I4C Lengths"): boolean
    var
        ReservEntry: Record "Reservation Entry";
        SupplyReservEntry: Record "Reservation Entry";
    begin
        if Length.FindLastReservEntryWithLotNo(ReservEntry, length."Lot No.") then begin
            if SupplyReservEntry.Get(ReservEntry."Entry No.", true) then begin
                ItemLedgerEntry.Reset();
                if ItemLedgerEntry.Get(SupplyReservEntry."Source Ref. No.") then
                    exit(true);
            end;
        end;
        exit(false);
    end;

    local procedure UpdateLotNoAndToleranceAndRememberEntryNoMapping(OutputLen: Record "I4C Len Cutting Output Len"; AsmHeader: Record "Assembly Header")
    var
        Lengths: Record "I4C Lengths";
        ReservEntryRec: Record "Reservation Entry";
        LastEntryNo: Integer;
        DemandLength: Record "I4C Lengths";
    begin
        Lengths.Reset();
        Lengths.SetRange("Source SystemId", AsmHeader.SystemId);
        Lengths.SetRange("Source Type", Database::"Assembly Header");
        Lengths.SetCurrentKey("Entry No.");

        if Lengths.FindLast() then begin
            LastEntryNo := Lengths."Entry No.";

            Lengths.Validate("Lot No.", OutputLen."Output Lot No.");

            if DemandLength.Get(OutputLen."Length Entry No.") then begin
                Lengths.Validate("Tolerance Type", DemandLength."Tolerance Type");
                Lengths.Validate("Under Delivery", DemandLength."Under Delivery");
                Lengths.Validate("Over Delivery", DemandLength."Over Delivery");
            end;

            Lengths.Modify(true);
        end;

        if not (LastEntryNo = 0) then begin
            if DictNewEntryToLenEntry.ContainsKey(LastEntryNo) then
                DictNewEntryToLenEntry.Set(LastEntryNo, OutputLen."Length Entry No.")
            else
                DictNewEntryToLenEntry.Add(LastEntryNo, OutputLen."Length Entry No.");
        end;
    end;

    local procedure CreateReservationForAssemblyHeaderLengths(AsmHeader: Record "Assembly Header")
    var
        Lengths: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
        EntryNo: Integer;
        SalesLength: Record "I4C Lengths";
    begin
        Lengths.Reset();
        Lengths.SetRange("Source SystemId", AsmHeader.SystemId);

        if Lengths.FindSet() then
            repeat
                DictNewEntryToLenEntry.Get(Lengths."Entry No.", EntryNo);

                SalesLength.Reset();
                SalesLength.Get(EntryNo);

                //UpdateLengthWithNewLotNo(Lengths, SalesLength);

                LengthReservation.ReserveLengthFromAssemblyHeader(SalesLength, AsmHeader, Lengths."Lot No.");
            until Lengths.Next() = 0;
    end;

    local procedure GetSalesLengthFromAsmHeaderLength(EntryNo: Integer): Record "I4C Lengths"
    var
        Length: Record "I4C Lengths";
    begin
        Length.Reset();
        Length.Get(EntryNo);

        if Length.FindSet() then
            exit(Length);

    end;

    local procedure GetReferenceType(var OutputLen: Record "I4C Len Cutting Output Len"): Integer
    var
        SourceLength: Record "I4C Lengths";
    begin
        if SourceLength.Get(OutputLen."Length Entry No.") then begin
            exit(SourceLength."Source Type");
        end;
    end;

    local procedure GetReferenceNumber(var OutputLen: Record "I4C Len Cutting Output Len"): Code[20]
    var
        SourceLength: Record "I4C Lengths";
    begin
        if SourceLength.Get(OutputLen."Length Entry No.") then begin
            exit(SourceLength."Source ID");
        end;
    end;

    var
        ItemLedgerEntry: Record "Item Ledger Entry";
        DictNewEntryToLenEntry: Dictionary of [Integer, Integer];
        NoOutputLengthsError: Label 'No output lengths found for session %1.';
        CuttingOrderCreatedMsg: Label 'Cutting order created successfully %1';
}
