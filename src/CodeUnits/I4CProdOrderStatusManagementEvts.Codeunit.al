codeunit 50121 "I4C ProdOrderStatusMgmt Evts"
{
    Subtype = Normal;
    // Caption = 'Subscribers for Prod. Order Mgmt.';

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Prod. Order Status Management", 'OnTransProdOrderLineOnBeforeTransferPOLineToPOLine', '', false, false)]
    local procedure HandleOnTransProdOrderLineOnBeforeTransferPOLineToPOLine(
        FromProdOrderLine: Record "Prod. Order Line"; var ToProdOrderLine: Record "Prod. Order Line"; NewStatus: Enum "Production Order Status")
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
    begin
        if (NewStatus = NewStatus::Released)
        and Item.Get(FromProdOrderLine."Item No.") then begin

            if Item."I4C Is Length Item" then begin
                if Lengths.FindByTypeAndSystemId(Database::"Prod. Order Line", FromProdOrderLine.SystemId, true) then
                    repeat
                        Lengths."Source SystemId" := ToProdOrderLine.SystemId;
                        Lengths."Source Subtype" := ToProdOrderLine.Status.AsInteger();
                        Lengths."Source ID" := ToProdOrderLine."Prod. Order No.";
                        Lengths."Source Prod. Order Line" := ToProdOrderLine."Line No.";

                        Lengths.Modify(false);

                    until Lengths.Next() = 0;
            end;

        end;

    end;

}