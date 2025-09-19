codeunit 50117 "I4C CreateProdOrderLines Evts"
{
    Subtype = Normal;
    // Caption = 'Subscribers for Prod. Order Mgmt.';

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Create Prod. Order Lines", 'OnBeforeProdOrderLineInsert', '', false, false)]
    local procedure HandleOnBeforeProdOrderLineInsert(
        var ProdOrderLine: Record "Prod. Order Line";
        var ProductionOrder: Record "Production Order";
        SalesLineIsSet: Boolean;
        var SalesLine: Record "Sales Line")
    var
        Item: Record Item;
    begin
        if Item.Get(ProductionOrder."Source No.") then begin
            if Item."I4C Is Length Item" then begin
                ProdOrderLine."I4C Length" := ProductionOrder."I4C Length";
                ProdOrderLine."I4C Num Of Lengths" := ProductionOrder."I4C Num Of Lengths";
            end;
        end;

    end;

}