codeunit 50100 "I4C Length Posting Handler"
{
    local procedure OpenDialogAndUpdateLengths(SourceType: Integer; SourceSystemId: Guid): Action
    var
        Lengths: Record "I4C Lengths";
        TempLengths: Record "I4C Lengths" temporary;
        ActionResult: Action;
    begin
        Lengths.FindByTypeAndSystemId(SourceType, SourceSystemId, false);

        case SourceType of
            Database::"Sales Line":
                Lengths.SetFilter("Status Issue", '<>%1', Lengths."Status Issue"::Shipped);
            Database::"Purchase Line":
                Lengths.SetFilter("Status Receipt", '<>%1', Lengths."Status Receipt"::Received);
            Database::"Transfer Line":
                begin
                    if TansferDirection = "Transfer direction"::Outbound then begin
                        Lengths.SetFilter("Status Issue", '<%1', Lengths."Status Issue"::Shipped.AsInteger());
                    end
                    else begin
                        Lengths.SetFilter("Status Issue", '%1', Lengths."Status Issue"::Shipped);
                    end;
                end;
        end;

        TempLengths.DeleteAll();

        if Lengths.FindSet() then
            repeat
                TempLengths.Init();
                TempLengths.TransferFields(Lengths);
                TempLengths.Insert();
            until Lengths.Next() = 0;

        ActionResult := Page.RunModal(Page::"I4C Select Lengths", TempLengths);

        if ActionResult = Action::LookupOK then begin
            if TempLengths.FindSet() then
                repeat
                    if Lengths.Get(TempLengths."Entry No.") then begin
                        Lengths."Post" := TempLengths."Post";
                        Lengths.Modify(false);
                    end;
                until TempLengths.Next() = 0;
        end;

        exit(ActionResult);
    end;

    local procedure UpdateSalesLine(var SalesLine: Record "Sales Line")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        Lengths.FindByTypeAndSystemId(Database::"Sales Line", SalesLine.SystemId, false);
        Lengths.SetRange("Post", true);
        Lengths.SetFilter("Status Issue", '<>%1', Lengths."Status Issue"::Shipped);

        if Lengths.FindSet() then
            repeat
                TotalLength += Lengths."Length Actual";
                TotalBase += Lengths.GetLengthActualInBaseUnits();
            until Lengths.Next() = 0;

        SalesLine.Validate("Qty. to Ship", TotalLength);
        SalesLine."Qty. to Ship (Base)" := TotalBase;
        SalesLine.Modify(false);
    end;

    local procedure HandleSalesLine(var RecRef: RecordRef)
    var
        SalesLine: Record "Sales Line";
        ActionResult: Action;
    begin
        RecRef.SetTable(SalesLine);

        ActionResult := OpenDialogAndUpdateLengths(Database::"Sales Line", SalesLine.SystemId);

        if ActionResult = Action::LookupOK then begin
            UpdateSalesLine(SalesLine);
        end;

        RecRef.GetTable(SalesLine);
    end;

    local procedure UpdatePurchaseLine(var PurchaseLine: Record "Purchase Line")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        Lengths.FindByTypeAndSystemId(Database::"Purchase Line", PurchaseLine.SystemId, false);
        Lengths.SetRange("Post", true);
        Lengths.SetFilter("Status Receipt", '<>%1', Lengths."Status Receipt"::Received);

        if Lengths.FindSet() then
            repeat
                TotalLength += Lengths."Length Actual";
                TotalBase += Lengths.GetLengthActualInBaseUnits();
            until Lengths.Next() = 0;

        PurchaseLine.Validate("Qty. to Receive", TotalLength);
        PurchaseLine."Qty. to Receive (Base)" := TotalBase;
        PurchaseLine.Modify(false);
    end;

    local procedure UpdateAsmHeader(var AsmHeader: Record "Assembly Header")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        Lengths.FindByTypeAndSystemId(Database::"Assembly Header", AsmHeader.SystemId, false);
        Lengths.SetRange("Post", true);
        Lengths.SetFilter("Status Receipt", '<>%1', Lengths."Status Receipt"::Received);

        if Lengths.FindSet() then
            repeat
                TotalLength += Lengths."Length Actual";
                TotalBase += Lengths.GetLengthActualInBaseUnits();
            until Lengths.Next() = 0;

        AsmHeader.Validate("Quantity to Assemble", TotalLength);
        AsmHeader."Quantity to Assemble (Base)" := TotalBase;

        AsmHeader.Modify(true);
    end;

    local procedure HandlePurchaseLine(var RecRef: RecordRef)
    var
        PurchaseLine: Record "Purchase Line";
        ActionResult: Action;
    begin
        RecRef.SetTable(PurchaseLine);

        ActionResult := OpenDialogAndUpdateLengths(Database::"Purchase Line", PurchaseLine.SystemId);

        if ActionResult = Action::LookupOK then begin
            UpdatePurchaseLine(PurchaseLine);
        end;

        RecRef.GetTable(PurchaseLine);
    end;

    local procedure HandleProdOrderLine(var RecRef: RecordRef)
    begin
        // Similar pattern — use LoadTempLengths with production-specific filters if needed
    end;

    local procedure HandleAsmHeader(var RecRef: RecordRef)
    var
        AsmHeader: Record "Assembly Header";
        ActionResult: Action;
    begin
        RecRef.SetTable(AsmHeader);

        ActionResult := OpenDialogAndUpdateLengths(Database::"Assembly Header", AsmHeader.SystemId);

        if ActionResult = Action::LookupOK then begin
            UpdateAsmHeader(AsmHeader);
        end;

        RecRef.GetTable(AsmHeader);
    end;

    local procedure UpdateTransferLine(var TransferLine: Record "Transfer Line")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        if TansferDirection = "Transfer direction"::Outbound then begin
            UpdateQtyToShipInTrasnferLine(TransferLine);
        end
        else begin
            UpdateQtyToReceiveInTrasnferLine(TransferLine);
        end;
    end;

    local procedure UpdateQtyToShipInTrasnferLine(var TransferLine: Record "Transfer Line")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        Lengths.FindByTypeAndSystemId(Database::"Transfer Line", TransferLine.SystemId, false);
        Lengths.SetRange("Post", true);
        Lengths.SetFilter("Status Issue", '<%1', Lengths."Status Issue"::Shipped.AsInteger());

        if Lengths.FindSet() then
            repeat
                TotalLength += Lengths."Length Actual";
                TotalBase += Lengths.GetLengthActualInBaseUnits();
            until Lengths.Next() = 0;

        TransferLine.Validate("Qty. to Ship", TotalLength);
        TransferLine."Qty. to Ship (Base)" := TotalBase;
        TransferLine.Modify(false);
    end;

    local procedure UpdateQtyToReceiveInTrasnferLine(var TransferLine: Record "Transfer Line")
    var
        Lengths: Record "I4C Lengths";
        TotalLength: Decimal;
        TotalBase: Decimal;
    begin
        Lengths.FindByTypeAndSystemId(Database::"Transfer Line", TransferLine.SystemId, false);
        Lengths.SetRange("Post", true);
        Lengths.SetFilter("Status Issue", '%1', Lengths."Status Issue"::Shipped);

        if Lengths.FindSet() then
            repeat
                TotalLength += Lengths."Length Actual";
                TotalBase += Lengths.GetLengthActualInBaseUnits();
            until Lengths.Next() = 0;

        TransferLine.Validate("Qty. to Receive", TotalLength);
        TransferLine."Qty. to Receive (Base)" := TotalBase;
        TransferLine.Modify(false);
    end;

    local procedure HandleTransferLine(var RecRef: RecordRef)
    var
        TransferLine: Record "Transfer Line";
        ActionResult: Action;
    begin
        RecRef.SetTable(TransferLine);

        ActionResult := OpenDialogAndUpdateLengths(Database::"Transfer Line", TransferLine.SystemId);

        if ActionResult = Action::LookupOK then begin
            UpdateTransferLine(TransferLine);
        end;

        RecRef.GetTable(TransferLine);
    end;

    procedure ProcessPosting(var RecRef: RecordRef)
    var
    begin
        ProcessPostingForSource(RecRef);
    end;

    local procedure ProcessPostingForSource(var RecRef: RecordRef)
    begin
        case RecRef.Number() of
            Database::"Sales Line":
                HandleSalesLine(RecRef);
            Database::"Purchase Line":
                HandlePurchaseLine(RecRef);
            Database::"Prod. Order Line":
                HandleProdOrderLine(RecRef);
            Database::"Assembly Header":
                HandleAsmHeader(RecRef);
            Database::"Transfer Line":
                HandleTransferLine(RecRef);
            else
                Error('Handler not implemented for source type: %1', RecRef.Number());
        end;
    end;

    procedure setTrasnferDirection(Direction: Enum "Transfer Direction")
    begin
        TansferDirection := Direction;
    end;

    var
        TansferDirection: Enum "Transfer Direction";
}
