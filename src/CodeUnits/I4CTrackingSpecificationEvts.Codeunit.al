codeunit 50135 "I4C Tracking Spec Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Tracking Specification", 'OnBeforeCheckItemTrackingByType', '', true, false)]
    local procedure OnBeforeCheckItemTrackingByType_FilterSelectedLengths(var ReservationEntry: Record "Reservation Entry"; var QtyToHandleBase: Decimal; var QtyToInvoiceBase: Decimal; var OnlyLot: Boolean; var Handle: Boolean; var Invoice: Boolean; var IsHandled: Boolean)
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
        LotNo: Code[50];
    begin
        if not ReservationEntry.FindLast() then
            exit;

        Item.Get(ReservationEntry."Item No.");
        IsLengthItem := Item."I4C Is Length Item";
        
        if IsLengthItem then begin
            FilterText := '';
            First:= true;
            
            Lengths.SetSourceFilter(ReservationEntry."Source Type", ReservationEntry."Source Subtype", ReservationEntry."Source ID", ReservationEntry."Source Ref. No.", false);
            Lengths.SetRange(Post, true); 

            if Lengths.FindSet() then
                repeat
                    LotNo := Lengths."Lot No.";
                    if Lengths.IsCuttingRequired() then begin
                        Error('Please perform cutting for lot %1 before shipping.', LotNo);
                    end;
                    if LotNo <>'' then begin
                        if not First then
                            FilterText += '|';
                        FilterText += Format(LotNo);
                        First := false;
                    end;
                until Lengths.Next() = 0;

            if FilterText <> '' then
                ReservationEntry.SetFilter("Lot No.", FilterText)
            else
                ReservationEntry.SetRange("Lot No.", '');
        end
    end;

    var
        IsLengthItem: Boolean;
}