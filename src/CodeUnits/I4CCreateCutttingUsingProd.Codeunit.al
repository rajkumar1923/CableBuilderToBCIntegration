codeunit 50149 "I4C Cutting Using Prod"
{
    procedure ProcessCuttingOrders(SessionID: Guid)
    var
        InputLen: Record "I4C Len Cutting Input Len";
        OutputLen: Record "I4C Len Cutting Output Len";
        CableParam: Record "I4C Cable Parameters";
    begin
        CableParam := CableParam.GetCompanyRecord();

        InputLen.Reset();
        InputLen.SetRange("Session Id", SessionId);
        InputLen.SetRange(Selected, true);

        if InputLen.FindSet() then
            repeat
                OutputLen.Reset();
                OutputLen.SetRange("Session Id", SessionId);
                OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");

                if OutputLen.FindSet() then
                    ProcessCuttingOrderUsingProd(SessionId, InputLen);
            until InputLen.Next() = 0;

        Message(CuttingOrderCreatedMessage);
    end;

    procedure ProcessCuttingOrderUsingProd(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len")
    var
        ProdOrder: Record "Production Order";
        ProdOrderLine: Record "Prod. Order Line";
        ProdOrderComponent: Record "Prod. Order Component";
    begin
        if IsNullGuid(SessionId) then
            exit;

        InitValues(SessionId, InputLen);

        ProdOrder := CreateProdOrder(SessionId, InputLen);

        ProdOrderLine := CreateProdOrderLine(SessionId, ProdOrder, InputLen);

        CreateProdOrderRouting(ProdOrder, ProdOrderLine);

        ProdOrderComponent := CreateProdOrderComponent(ProdOrder, ProdOrderLine, ProdBOMLine);

        ComponentReserveAndDemandLengthReserve(SessionId, ProdOrderLine, ProdOrderComponent, InputLen);

        CreateAllocationForProdOrderLine(ProdOrderLine);
    end;

    local procedure InitValues(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len")
    var
        CableParam: Record "I4C Cable Parameters";
    begin
        CableParam := CableParam.GetCompanyRecord();

        TotalQty := GetTotalOutputQty(SessionId, InputLen);

        if TotalQty = 0 then
            Error(NoOutputLengthsError, SessionId);

        CuttingTemplateItem.Get(CableParam."Cutting Item No.");

        if CuttingTemplateItem.IsEmpty() then
            Error(CuttingTemplateItemNotFound, CableParam."Cutting Item No.");

        ProdBOMHeader.Get(CuttingTemplateItem."Production BOM No.");

        ProdBOMLine := GetCuttingTemplateBOMLine(ProdBOMHeader);

        RoutingHeader.Get(CuttingTemplateItem."Routing No.");
    end;

    local procedure GetTotalOutputQty(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len"): Decimal
    var
        TotalQty: Decimal;
        OutputLen: Record "I4C Len Cutting Output Len";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");
        OutputLen.SetRange(Selected, true);

        if OutputLen.FindSet() then
            repeat
                TotalQty += OutputLen."Cut Length";
            until OutputLen.Next() = 0;

        exit(TotalQty);
    end;

    local procedure GetCuttingTemplateBOMLine(CuttingTemplateBOMHeader: Record "Production BOM Header"): Record "Production BOM Line"
    var
        CuttingTemplateBOMLine: Record "Production BOM Line";
    begin
        CuttingTemplateBOMLine.Reset();

        CuttingTemplateBOMLine.SetRange("Production BOM No.", CuttingTemplateBOMHeader."No.");
        if CuttingTemplateBOMLine.FindFirst() then
            exit(CuttingTemplateBOMLine);

    end;

    local procedure CreateProdOrder(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len"): Record "Production Order"
    var
        ProdOrder: Record "Production Order";
    begin
        ProdOrder.Init();

        ProdOrder.Validate("No.", '');
        ProdOrder.Validate(Status, "Production Order Status"::Released);
        ProdOrder.Validate("Source Type", "Prod. Order Source Type"::Item);
        ProdOrder.Validate("Source No.", InputLen."Item No.");
        ProdOrder.Validate("Location Code", InputLen."Location Code");
        ProdOrder.Validate(Quantity, TotalQty);
        ProdOrder.Validate("Routing No.", CuttingTemplateItem."Routing No.");
        ProdOrder.Validate("I4C Is Cutting Order", true);
        ProdOrder.Validate("I4C Reference Type", GetReferenceType(SessionId, InputLen));
        ProdOrder.Validate("I4C Reference Number", GetReferenceNumber(SessionId, InputLen));

        ProdOrder.Insert(true);

        exit(ProdOrder);
    end;

    local procedure CreateProdOrderLine(SessionId: Guid; ProdOrder: Record "Production Order"; var InputLen: Record "I4C Len Cutting Input Len"): Record "Prod. Order Line"
    var
        ProdOrderLine: Record "Prod. Order Line";
        SourceLength: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
        OutputLen: Record "I4C Len Cutting Output Len";
    begin

        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");
        OutputLen.SetRange(Selected, true);

        if OutputLen.FindSet() then
            repeat
                if IsNullGuid(ProdOrderLine.SystemId) then begin

                    ProdOrderLine.Init();

                    ProdOrderLine."Line No." := 10000;
                    ProdOrderLine.Validate(Status, ProdOrder.Status);
                    ProdOrderLine.Validate("Prod. Order No.", ProdOrder."No.");
                    ProdOrderLine.Validate("Item No.", ProdOrder."Source No.");
                    ProdOrderLine.Validate("Location Code", OutputLen."Location Code");
                    ProdOrderLine.Validate("Routing No.", ProdOrder."Routing No.");

                    ProdOrderLine.Validate("I4C Num Of Lengths", 1);
                    ProdOrderLine.Validate("I4C Length", OutputLen."Cut Length");

                    ProdOrderLine.Insert(true);
                end
                else begin

                    ProdOrderLine.Validate("I4C Num Of Lengths", 1);
                    ProdOrderLine.Validate("I4C Length", OutputLen."Cut Length");

                    ProdOrderLine.Modify(true);
                end;

                UpdateLotNoAndToleranceForProdOrderLineLength(OutputLen, ProdOrderLine);

            until OutputLen.Next() = 0;

        exit(ProdOrderLine);
    end;

    local procedure CreateProdOrderRouting(ProdOrder: Record "Production Order"; ProdOrderLine: Record "Prod. Order Line")
    var
        ProdOrderRoutingLines: Record "Prod. Order Routing Line";
        ProdOrderCodeUnit: Codeunit "Calculate Prod. Order";
        RoutingLines: Record "Routing Line";
    begin
        RoutingLines.Reset();
        RoutingLines.SetRange("Routing No.", RoutingHeader."No.");
        if RoutingLines.FindSet() then
            repeat
                ProcessRoutingLine(RoutingLines, ProdOrderRoutingLines, ProdOrderLine);

            until RoutingLines.Next() = 0;
    end;

    local procedure ProcessRoutingLine(var RoutingLine: Record "Routing Line"; var ProdOrderRoutingLine: Record "Prod. Order Routing Line"; var ProdOrderLine: Record "Prod. Order Line")
    var
        IsHandled: Boolean;
        ProdOrderCodeUnit: Codeunit "Calculate Prod. Order";
        WorkCenter: Record "Work Center";
        MachineCenter: Record "Machine Center";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
    begin

        ProdOrderRoutingLine.Init();
        ProdOrderRoutingLine.Status := ProdOrderLine.Status;
        ProdOrderRoutingLine."Prod. Order No." := ProdOrderLine."Prod. Order No.";
        ProdOrderRoutingLine."Routing Reference No." := ProdOrderLine."Routing Reference No.";
        ProdOrderRoutingLine."Routing No." := ProdOrderLine."Routing No.";
        ProdOrderRoutingLine.CopyFromRoutingLine(RoutingLine);
        case ProdOrderRoutingLine.Type of
            ProdOrderRoutingLine.Type::"Work Center":
                begin
                    WorkCenter.Get(RoutingLine."Work Center No.");
                    ProdOrderRoutingLine."Flushing Method" := WorkCenter."Flushing Method";
                end;
            ProdOrderRoutingLine.Type::"Machine Center":
                begin
                    MachineCenter.Get(ProdOrderRoutingLine."No.");
                    ProdOrderRoutingLine."Flushing Method" := MachineCenter."Flushing Method";
                end;
        end;

        MfgCostCalcMgt.CalcRoutingCostPerUnit(
            ProdOrderRoutingLine.Type, ProdOrderRoutingLine."No.",
            ProdOrderRoutingLine."Direct Unit Cost", ProdOrderRoutingLine."Indirect Cost %", ProdOrderRoutingLine."Overhead Rate",
            ProdOrderRoutingLine."Unit Cost per", ProdOrderRoutingLine."Unit Cost Calculation");


        ProdOrderRoutingLine.Validate("Direct Unit Cost");
        ProdOrderRoutingLine."Starting Time" := ProdOrderLine."Starting Time";
        ProdOrderRoutingLine."Starting Date" := ProdOrderLine."Starting Date";
        ProdOrderRoutingLine."Ending Time" := ProdOrderLine."Ending Time";
        ProdOrderRoutingLine."Ending Date" := ProdOrderLine."Ending Date";
        ProdOrderRoutingLine.UpdateDatetime();
        ProdOrderRoutingLine.Insert();

    end;

    local procedure CreateProdOrderComponent(ProdOrder: Record "Production Order"; ProdOrderLine: Record "Prod. Order Line"; ProdBOMLine: Record "Production BOM Line"): Record "Prod. Order Component"
    var
        ProdOrderComponent: Record "Prod. Order Component";
        lengthReservation: Codeunit "I4C Length Reservation";
    begin
        if IsNullGuid(ProdOrderComponent.SystemId) then begin
            ProdOrderComponent.Init();

            ProdOrderComponent."Line No." := 10000;
            ProdOrderComponent.Validate(Status, ProdOrder.Status);
            ProdOrderComponent.Validate("Prod. Order No.", ProdOrder."No.");
            ProdOrderComponent.Validate("Prod. Order Line No.", ProdOrderLine."Line No.");
            ProdOrderComponent.Validate("Item No.", ProdOrderLine."Item No.");
            ProdOrderComponent.Validate(Status, ProdOrder.Status);
            ProdOrderComponent.Validate("Quantity per", 1);
            ProdOrderComponent.Validate("Routing Link Code", ProdBOMLine."Routing Link Code");
            ProdOrderComponent.Validate("Location Code", ProdOrderLine."Location Code");

            ProdOrderComponent.Insert(true);

            exit(ProdOrderComponent);
        end;
    end;

    local procedure ComponentReserveAndDemandLengthReserve(SessionId: Guid; ProdOrderLine: Record "Prod. Order Line"; ProdOrderComponent: Record "Prod. Order Component"; var InputLen: Record "I4C Len Cutting Input Len")
    var
        OutputLen: Record "I4C Len Cutting Output Len";
        DemandLength: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");
        OutputLen.SetRange(Selected, true);

        if OutputLen.FindSet() then
            repeat

                ItemLedgerEntry := GetItemLedgerEntryFromOutputLen(OutputLen);

                if DemandLength.Get(OutputLen."Length Entry No.") then begin
                    LengthReservation.CancelReservation(DemandLength, false);
                end;

                LengthReservation.CreateReservationForProdLineComponent(ItemLedgerEntry, ProdOrderComponent);

                if DemandLength.Get(OutputLen."Length Entry No.") then begin
                    LengthReservation.ReserveLengthFromProdOrderLine(DemandLength, ProdOrderLine, OutputLen."Output Lot No.");
                end;

            until OutputLen.Next() = 0;
    end;

    local procedure GetItemLedgerEntryFromOutputLen(var OutputLen: Record "I4C Len Cutting Output Len"): Record "Item Ledger Entry"
    var
        ItemLegerEntry: Record "Item Ledger Entry";
        SourceLength: Record "I4C Lengths";
        ReservEntry: Record "Reservation Entry";
        SupplyReservEntry: Record "Reservation Entry";
    begin
        if SourceLength.Get(OutputLen."Length Entry No.") then begin
            if SourceLength.FindLastReservEntryWithLotNo(ReservEntry, SourceLength."Lot No.") then begin
                if SupplyReservEntry.Get(ReservEntry."Entry No.", true) then begin
                    if ItemLegerEntry.Get(SupplyReservEntry."Source Ref. No.") then
                        exit(ItemLegerEntry);
                end;
            end;
        end;
    end;

    local procedure CreateAllocationForProdOrderLine(var ProdOrderLine: Record "Prod. Order Line")
    var
        AllocMgt: Codeunit "I4C Prod. Comp. Allocation Mgt";
        Lengths: Record "I4C Lengths";
    begin
        Lengths.Reset();
        Lengths.SetRange("Source Type", Database::"Prod. Order Line");
        Lengths.SetRange("Source SystemId", ProdOrderLine.SystemId);
        Lengths.Findset();

        AllocMgt.ProcessAllocationForProdOrderLine(ProdOrderLine, Lengths);
    end;

    local procedure UpdateLotNoAndToleranceForProdOrderLineLength(OutputLen: Record "I4C Len Cutting Output Len"; ProdOrderLine: Record "Prod. Order Line")
    var
        Lengths: Record "I4C Lengths";
        DemandLength: Record "I4C Lengths";
    begin
        Lengths.Reset();
        Lengths.SetRange("Source SystemId", ProdOrderLine.SystemId);
        Lengths.SetRange("Source Type", Database::"Prod. Order Line");
        Lengths.SetCurrentKey("Entry No.");

        if Lengths.FindLast() then begin

            Lengths.Validate("Lot No.", OutputLen."Output Lot No.");

            if DemandLength.Get(OutputLen."Length Entry No.") then begin
                Lengths.Validate("Tolerance Type", DemandLength."Tolerance Type");
                Lengths.Validate("Under Delivery", DemandLength."Under Delivery");
                Lengths.Validate("Over Delivery", DemandLength."Over Delivery");
            end;

            Lengths.Modify(true);

        end;
    end;

    local procedure GetReferenceType(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len"): Integer
    var
        OutputLen: Record "I4C Len Cutting Output Len";
        SourceLength: Record "I4C Lengths";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");
        OutputLen.SetRange(Selected, true);

        if OutputLen.FindFirst() then begin
            if SourceLength.Get(OutputLen."Length Entry No.") then begin
                exit(SourceLength."Source Type");
            end;
        end;

    end;

    local procedure GetReferenceNumber(SessionId: Guid; var InputLen: Record "I4C Len Cutting Input Len"): Code[20]
    var
        OutputLen: Record "I4C Len Cutting Output Len";
        SourceLength: Record "I4C Lengths";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);
        OutputLen.SetRange("Input Lot No.", InputLen."Lot No.");
        OutputLen.SetRange(Selected, true);

        if OutputLen.FindFirst() then begin
            if SourceLength.Get(OutputLen."Length Entry No.") then begin
                exit(SourceLength."Source ID");
            end;
        end;

    end;

    var
        NoOutputLengthsError: Label 'No output lengths found for session %1.';
        CuttingOrderCreatedMessage: Label 'Cutting order created successfully';
        CuttingTemplateItemNotFound: Label 'Cutting template item %1 is empty or not found.';
        TotalQty: Decimal;
        CuttingTemplateItem: Record Item;
        ProdBOMHeader: Record "Production BOM Header";
        ProdBOMLine: Record "Production BOM Line";
        RoutingHeader: Record "Routing Header";

}
