codeunit 50148 "I4C AddOnIntegrManagement Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Check Prod. Order Status", 'OnBeforeCheckReceiptOrderStatus', '', true, false)]
    local procedure OnBeforeCheckReceiptOrderStatus(SalesLine: Record "Sales Line"; var Checked: Boolean)
    begin
        if SalesLine.GetItem()."I4C Is Length Item" then begin
            Checked := true;
        end;
    end;
}