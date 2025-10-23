tableextension 50143 "I4C Reservation Entry Ext" extends "Reservation Entry"
{
    procedure FilterReservationEntriesForLenItems()
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
    begin
        Item.Get(Rec."Item No.");
        IsLengthItem := Item."I4C Is Length Item";

        if IsLengthItem then begin
            FilterText := '';
            First:= true;
            Lengths.SetSourceFilter(Rec."Source Type", Rec."Source Subtype", Rec."Source ID", Rec."Source Ref. No.", false);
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
                Rec.SetFilter("Lot No.", FilterText)
            else
                Rec.SetRange("Lot No.", '');
        end
    end;
    
    var
        IsLengthItem: Boolean;
}