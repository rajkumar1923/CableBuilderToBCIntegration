codeunit 50103 "I4C Item Tracking Mgmt Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Tracking Management", 'OnBeforeCopyItemTracking3', '', false, false)]
    local procedure OnBeforeCopyItemTracking3(var ReservEntry: Record "Reservation Entry"; ToRowID: Text[250]; SwapSign: Boolean; SkipReservation: Boolean)
    var
        ProdOrderLine: Record "Prod. Order Line";
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
    begin
        if ReservEntry."Source Type" = Database::"Prod. Order Line" then begin
            if ProdOrderLine.Get(ProdOrderLine.Status::Released, ReservEntry."Source Id", ReservEntry."Source Prod. Order Line") then begin
                Item.Get(ProdOrderLine."Item No.");

                if Item."I4C Is Length Item" then begin
                    FilterText := '';
                    First := true;
                    Lengths.SetRange("Source Type", Database::"Prod. Order Line");
                    Lengths.SetRange("Source SystemId", ProdOrderLine.SystemId);
                    Lengths.SetRange(Post, true);

                    if Lengths.FindSet(false) then
                        repeat
                            if not First then
                                FilterText += '|';
                            FilterText += Format(Lengths."Lot No.");
                            First := false;
                        until Lengths.Next() = 0;

                    // 🔹 Step 4: Apply the filter to the ReservationEntry record
                    if FilterText <> '' then
                        ReservEntry.SetFilter("Lot No.", FilterText)
                    else
                        // No selected lengths => no reservation validation should occur
                        ReservEntry.SetRange("Entry No.", 0);
                end
            end;
        end;

    end;


}
