codeunit 50131 "I4C Sales Line-Reserve"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales Line-Reserve", 'OnTransferSalesLineToItemJnlLineOnBeforeInitRecordSet', '', false, false)]
    local procedure OnTransferSalesLineToItemJnlLineOnBeforeInitRecordSet_FilterLengthReservationEntries(
        var OldReservationEntry: Record "Reservation Entry")
    begin
        if not OldReservationEntry.FindLast() then
            exit;                                      

        OldReservationEntry.I4CFilterReservationEntriesForLenItems();
    end;
}
 