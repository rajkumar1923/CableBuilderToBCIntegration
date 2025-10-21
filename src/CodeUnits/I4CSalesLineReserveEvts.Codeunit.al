codeunit 50131 "I4C Sales Line-Reserve"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales Line-Reserve", 'OnTransferSalesLineToItemJnlLineOnBeforeInitRecordSet', '', false, false)]
    local procedure OnTransferSalesLineToItemJnlLineOnBeforeInitRecordSet_FilterLengthReservationEntries(
        var OldReservationEntry: Record "Reservation Entry")
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
    begin
        if not OldReservationEntry.FindLast() then
            exit;                                      

        Item.Get(OldReservationEntry."Item No.");
        IsLengthItem := Item."I4C Is Length Item";

        if IsLengthItem then begin
            FilterText := '';
            First:= true;
            Lengths.SetSourceFilter(OldReservationEntry."Source Type", OldReservationEntry."Source Subtype", OldReservationEntry."Source ID", OldReservationEntry."Source Ref. No.", false);
            Lengths.SetRange(Post, true); 

            if Lengths.FindSet() then
                repeat
                    if Lengths."Lot No." <> '' then begin
                        if not First then
                            FilterText += '|';
                        FilterText += Format(Lengths."Lot No.");
                        First := false;
                    end;
                until Lengths.Next() = 0;

            if FilterText <> '' then
                OldReservationEntry.SetFilter("Lot No.", FilterText)
            else
                OldReservationEntry.SetRange("Lot No.", '');
        end
    end;

    var
        IsLengthItem: Boolean;
}
 