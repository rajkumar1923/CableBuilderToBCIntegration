codeunit 50136 "I4C Reservation EngineMgt Evts"
{

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reservation Engine Mgt.", 'OnCloseReservEntryOnAfterReservEntry2Get', '', true, false)]
    local procedure OnCloseReservEntryOnAfterReservEntry2Get(var ReservEntry2: Record "Reservation Entry"; var ReservEntry: Record "Reservation Entry")
    var
        DemandReservEntry: Record "Reservation Entry";
        SupplyReservEntry: Record "Reservation Entry";
        Item: Record Item;
    begin
        DemandReservEntry := ReservEntry2;
        SupplyReservEntry := ReservEntry;

        Item.Get(ReservEntry."Item No.");
        if Item."I4C Is Length Item" then begin
            case SupplyReservEntry."Source Type" of
                Database::"Prod. Order Line":
                    begin
                        UpdateStatusForDemandLength(DemandReservEntry);
                    end;
                Database::"Assembly Header":
                    begin
                        UpdateStatusForDemandLength(DemandReservEntry);
                    end;
            end;
        end;
    end;

    local procedure UpdateStatusForDemandLength(var DemandReservEntry: Record "Reservation Entry")
    var
        DemandLength: Record "I4C Lengths";
    begin
        DemandLength.Reset();
        DemandLength.SetRange("Source Type", DemandReservEntry."Source Type");
        DemandLength.SetRange("Source ID", DemandReservEntry."Source ID");
        DemandLength.SetRange("Lot No.", DemandReservEntry."Lot No.");
        DemandLength.SetRange("Source Ref. No.", DemandReservEntry."Source Ref. No.");
        DemandLength.SetRange("Status Issue", DemandLength."Status Issue"::ReservedOrdered);

        if DemandLength.FindSet() then begin
            DemandLength."Lot No." := '';
            DemandLength."Reservation Entry No" := 0;
            DemandLength.Validate("Length Actual", DemandLength."Length In order Unit");
            DemandLength."Status Issue" := "I4C Length Status Issue"::Open;
            DemandLength."Is Cutting Required" := false;

            DemandLength.Modify(true);
        end;

    end;
}