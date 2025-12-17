codeunit 50108 "I4C NonLen RelItem Cut By Prd"
{
    Subtype = Normal;

    procedure ProcessCuttingOrders(SessionID: Guid; var SupplyRec: Record "I4C Supply")
    var
        RelItemOutput: Record "I4C Related Item Output";
    begin

        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            ProcessCuttingOrderUsingProd(SessionId, SupplyRec);

        Message(CuttingOrderCreatedMessage);
    end;

    procedure ProcessCuttingOrderUsingProd(SessionId: Guid; var SupplyRec: Record "I4C Supply")
    var
        ProdOrder: Record "Production Order";
        ProdOrderLine: Record "Prod. Order Line";
        ProdOrderComponent: Record "Prod. Order Component";
    begin
        if IsNullGuid(SessionId) then
            exit;

        InitValues(SessionId, SupplyRec);

        ProdOrder := CreateProdOrder(SessionId, SupplyRec);

        ProdOrderLine := CreateProdOrderLine(SessionId, ProdOrder, SupplyRec);

        CreateProdOrderRouting(ProdOrder, ProdOrderLine);

        ProdOrderComponent := CreateProdOrderComponent(ProdOrder, ProdOrderLine, ProdBOMLine);

        ComponentReserveAndDemandLengthReserve(SessionId, ProdOrderLine, ProdOrderComponent, SupplyRec);

        if IsLengthItem then
            CreateAllocationForProdOrderLine(ProdOrderLine);
    end;

    local procedure InitValues(SessionId: Guid; var SupplyRec: Record "I4C Supply")
    var
        CableParam: Record "I4C Cable Parameters";
        Item: Record Item;
    begin
        CableParam := CableParam.GetCompanyRecord();

        InitInputAndOutputItems(SessionId, SupplyRec);

        TotalQty := GetTotalOutputQty(SessionId, SupplyRec);

        if TotalQty = 0 then
            Error(NoOutputLengthsError, SessionId);

        CuttingTemplateItem.Get(CableParam."Cutting Item No.");

        if CuttingTemplateItem.IsEmpty() then
            Error(CuttingTemplateItemNotFound, CableParam."Cutting Item No.");

        ProdBOMHeader.Get(CuttingTemplateItem."Production BOM No.");

        ProdBOMLine := GetCuttingTemplateBOMLine(ProdBOMHeader);

        RoutingHeader.Get(CuttingTemplateItem."Routing No.");

        if Item."I4C Is Length Item" then
            IsLengthItem := true;
    end;

    local procedure InitInputAndOutputItems(SessionId: Guid; var SupplyRec: Record "I4C Supply")
    var
        RelItemOutput: Record "I4C Related Item Output";
    begin
        InputItem := SupplyRec."Item No.";

        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindFirst() then
            OutputItem := RelItemOutput."Item No.";

    end;

    local procedure GetTotalOutputQty(SessionId: Guid; var SupplyRec: Record "I4C Supply"): Decimal
    var
        TotalQty: Decimal;
        RelItemOutput: Record "I4C Related Item Output";
    begin
        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            repeat
                TotalQty += RelItemOutput."Cut Length";
            until RelItemOutput.Next() = 0;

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

    local procedure CreateProdOrder(SessionId: Guid; var SupplyRec: Record "I4C Supply"): Record "Production Order"
    var
        ProdOrder: Record "Production Order";
    begin
        ProdOrder.Init();

        ProdOrder.Validate("No.", '');
        ProdOrder.Validate(Status, "Production Order Status"::Released);
        ProdOrder.Validate("Source Type", "Prod. Order Source Type"::Item);
        ProdOrder.Validate("Source No.", OutputItem);
        ProdOrder.Validate("Location Code", SupplyRec."Location Code");
        ProdOrder.Validate(Quantity, TotalQty);
        ProdOrder.Validate("Routing No.", CuttingTemplateItem."Routing No.");
        ProdOrder.Validate("I4C Is Cutting Order", true);
        ProdOrder.Validate("I4C Reference Type", GetReferenceType(SessionId, SupplyRec));
        ProdOrder.Validate("I4C Reference Number", GetReferenceNumber(SessionId, SupplyRec));

        ProdOrder.Insert(true);

        exit(ProdOrder);
    end;

    local procedure CreateProdOrderLine(SessionId: Guid; ProdOrder: Record "Production Order"; var SupplyRec: Record "I4C Supply"): Record "Prod. Order Line"
    var
        ProdOrderLine: Record "Prod. Order Line";
        SourceLength: Record "I4C Lengths";
        RelItemOutput: Record "I4C Related Item Output";
    begin

        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            repeat
                if IsNullGuid(ProdOrderLine.SystemId) then begin

                    ProdOrderLine.Init();

                    ProdOrderLine."Line No." := 10000;
                    ProdOrderLine.Validate(Status, ProdOrder.Status);
                    ProdOrderLine.Validate("Prod. Order No.", ProdOrder."No.");
                    ProdOrderLine.Validate("Item No.", ProdOrder."Source No.");
                    ProdOrderLine.Validate("Location Code", RelItemOutput."Location Code");
                    ProdOrderLine.Validate("Routing No.", ProdOrder."Routing No.");

                    ProdOrderLine.Validate(Quantity, RelItemOutput."Cut Length");

                    ProdOrderLine.Insert(true);


                end

            // UpdateLotNoAndToleranceForProdOrderLineLength(RelItemOutput, ProdOrderLine);

            until RelItemOutput.Next() = 0;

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
            ProdOrderComponent.Validate("Item No.", InputItem);
            ProdOrderComponent.Validate(Status, ProdOrder.Status);
            ProdOrderComponent.Validate("Quantity per", 1);
            ProdOrderComponent.Validate("Routing Link Code", ProdBOMLine."Routing Link Code");
            ProdOrderComponent.Validate("Location Code", ProdOrderLine."Location Code");

            ProdOrderComponent.Insert(true);

            exit(ProdOrderComponent);
        end;
    end;

    local procedure ComponentReserveAndDemandLengthReserve(SessionId: Guid; ProdOrderLine: Record "Prod. Order Line"; ProdOrderComponent: Record "Prod. Order Component"; var SupplyRec: Record "I4C Supply")
    var
        RelItemOutput: Record "I4C Related Item Output";
        DemandLength: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
        ItemLedgerEntry: Record "Item Ledger Entry";
        GeneralReservation: Codeunit "I4C General Reservation";
    begin
        RelItemOutput.Reset();
        RelItemOutput.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            RelItemOutput.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if RelItemOutput.FindSet() then
            repeat

                ItemLedgerEntry := GetItemLedgerEntryFromRelItemOutput(SupplyRec);

                // if DemandLength.Get(RelItemOutput."Length Entry No.") then begin
                //     LengthReservation.CancelReservation(DemandLength);
                // end;

                LengthReservation.CreateReservationForProdLineComponentUsingSupplyRec(SupplyRec, ProdOrderComponent);

                if (IsLengthItem) then begin
                    if DemandLength.Get(RelItemOutput."Length Entry No.") then begin
                        LengthReservation.ReserveLengthFromProdOrderLine(DemandLength, ProdOrderLine, RelItemOutput."Output Lot No.");
                    end
                end
                else begin
                    GeneralReservation.ReserveQtyFromProdOrderLine(RelItemOutput, ProdOrderLine, RelItemOutput."Output Lot No.", SupplyRec);
                end;
            until RelItemOutput.Next() = 0;
    end;

    local procedure GetItemLedgerEntryFromRelItemOutput(var SupplyRec: Record "I4C Supply"): Record "Item Ledger Entry"
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin

        if SupplyRec."Source Type" = Database::"Item Ledger Entry" then begin
            if ItemLedgerEntry.Get(SupplyRec."Source Ref. No.") then
                exit(ItemLedgerEntry);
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

    // local procedure UpdateLotNoAndToleranceForProdOrderLineLength(RelItemOutput: Record "I4C Related Item Output"; ProdOrderLine: Record "Prod. Order Line")
    // var
    //     Lengths: Record "I4C Lengths";
    //     DemandLength: Record "I4C Lengths";
    // begin
    //     Lengths.Reset();
    //     Lengths.SetRange("Source SystemId", ProdOrderLine.SystemId);
    //     Lengths.SetRange("Source Type", Database::"Prod. Order Line");
    //     Lengths.SetCurrentKey("Entry No.");

    //     if Lengths.FindLast() then begin

    //         Lengths.Validate("Lot No.", RelItemOutput."Output Lot No.");

    //         if DemandLength.Get(RelItemOutput."Length Entry No.") then begin
    //             Lengths.Validate("Tolerance Type", DemandLength."Tolerance Type");
    //             Lengths.Validate("Under Delivery", DemandLength."Under Delivery");
    //             Lengths.Validate("Over Delivery", DemandLength."Over Delivery");
    //         end;

    //         Lengths.Modify(true);

    //     end;
    // end;

    local procedure GetReferenceType(SessionId: Guid; var SupplyRec: Record "I4C Supply"): Integer
    var
        OutputLen: Record "I4C Related Item Output";
        SourceLength: Record "I4C Lengths";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            OutputLen.SetRange("Input Lot No.", SupplyRec."Lot No.");

        if OutputLen.FindFirst() then begin
            if SourceLength.Get(OutputLen."Length Entry No.") then begin
                exit(SourceLength."Source Type");
            end;
        end;
    end;

    local procedure GetReferenceNumber(SessionId: Guid; var SupplyRec: Record "I4C Supply"): Code[20]
    var
        OutputLen: Record "I4C Related Item Output";
        SourceLength: Record "I4C Lengths";
    begin
        OutputLen.Reset();
        OutputLen.SetRange("Session Id", SessionId);

        if SupplyRec."Lot No." <> '' then
            OutputLen.SetRange("Input Lot No.", SupplyRec."Lot No.");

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
        InputItem: Code[20];
        OutputItem: Code[20];
        TotalQty: Decimal;
        IsLengthItem: Boolean;
        CuttingTemplateItem: Record Item;
        ProdBOMHeader: Record "Production BOM Header";
        ProdBOMLine: Record "Production BOM Line";
        RoutingHeader: Record "Routing Header";

}