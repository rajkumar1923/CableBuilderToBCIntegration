codeunit 50142 "I4C Purch. Line-Reserve"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch. Line-Reserve", 'OnTransferPurchLineToItemJnlLineOnBeforeInitRecordSet', '', false, false)]
    local procedure OnTransferPurchLineToItemJnlLineOnBeforeInitRecordSet_FilterReservationEntries(
        var OldReservationEntry: Record "Reservation Entry")
    begin
        if not OldReservationEntry.FindLast() then
            exit;                                      

        OldReservationEntry.I4CFilterReservationEntriesForLenItems();
    end;
}
 