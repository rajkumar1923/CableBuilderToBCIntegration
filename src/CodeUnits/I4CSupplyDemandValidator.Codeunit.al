codeunit 50133 "I4C Supply-Demand Validator"
{
    procedure ValidateSupplyAgainstDemand(
        SupplyLength: Record "I4C Lengths";
        var DemandLength: Record "I4C Lengths"): boolean
    var
        SupplyReservEntry: Record "Reservation Entry";
        DemandReservEntry: Record "Reservation Entry";
    begin
        SupplyReservEntry.SetRange("Lot No.", SupplyLength."Lot No.");
        SupplyReservEntry.SetRange("Source Type", SupplyLength."Source Type");
        SupplyReservEntry.SetRange("Source ID", SupplyLength."Source ID");
        SupplyReservEntry.SetRange("Reservation Status", SupplyReservEntry."Reservation Status"::Reservation);

        if SupplyReservEntry.Count > 1 then
            Error(CannotEditSupplyForMultipleDemands);

        if SupplyReservEntry.FindFirst() then begin
            DemandReservEntry.Get(SupplyReservEntry."Entry No.", false);
            DemandLength.SetSourceFilter(
                DemandReservEntry."Source Type",
                DemandReservEntry."Source Subtype",
                DemandReservEntry."Source ID",
                DemandReservEntry."Source Ref. No.",
                false);

            DemandLength.SetSourceFilter(
                DemandReservEntry."Source Batch Name",
                DemandReservEntry."Source Prod. Order Line");

            DemandLength.SetRange("Lot No.", DemandReservEntry."Lot No.");

            if (DemandLength.FindFirst()) then begin
                if DemandLength.GetUnderDeliveryValueInBaseUnits() > SupplyLength.GetLengthActualInBaseUnits() then
                    Error(
                        CannotReduceSupplyBelowDemand,
                        SupplyLength.GetLengthActualInBaseUnits(),
                        DemandLength."Source ID",
                        DemandLength."Lot No.")
                else
                    exit(true);
            end;
        end;

        exit(false);
    end;

    var
        CannotEditSupplyForMultipleDemands: Label 'The supply length is linked to multiple demand lengths. Please unreserve the demands before making changes to this supply.';

        CannotReduceSupplyBelowDemand: Label 'The new supply quantity (%1) is too low to cover the reserved demand linked to Sales Order %2 (Lot %3). Please either increase the supply length or update the reservation.';
}