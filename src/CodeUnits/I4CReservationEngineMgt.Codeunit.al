codeunit 50136 "I4C Reservation EngineMgt Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reservation Engine Mgt.", 'OnBeforeCloseReservEntry', '', true, false)]
    local procedure OnBeforeCloseReservEntry(var ReservEntry: Record "Reservation Entry"; var ReTrack: Boolean; DeleteAll: Boolean; var SkipDeleteReservEntry: Boolean)
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
    begin
        // Lengths.Reset();

        // Lengths.SetRange("Lot No.", ReservEntry."Lot No.");
        // Lengths.SetRange("Reservation Entry No", ReservEntry."Entry No.");

        // Item.Get(ReservEntry."Item No.");

        // if (ReservEntry."Reservation Status" = ReservEntry."Reservation Status"::Reservation)
        // and (Item."I4C Is Length Item") then begin
        //     if Lengths.FindSet() then begin
        //         Lengths."Lot No." := '';
        //         Lengths."Reservation Entry No" := 0;
        //         Lengths.Validate("Length Actual", Lengths."Length In order Unit");
        //         Lengths."Status Issue" := "I4C Length Status Issue"::Open;
        //         Lengths."Is Cutting Required" := false;

        //         Lengths.Modify(true);
        //     end;
        // end;
    end;
}