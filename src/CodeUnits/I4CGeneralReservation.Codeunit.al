codeunit 50110 "I4C General Reservation"
{
    Subtype = Normal;

    procedure ReserveQtyFromProdOrderLine(var RelItemOutput: Record "I4C Related Item Output"; var ProdOrderLine: Record "Prod. Order Line"; var LotNo: Code[10]; var SupplyRec: Record "I4C Supply")
    var
        SalesLine: Record "Sales Line";
    begin
        case RelItemOutput."Source Type" of
            Database::"Sales Line":
                begin
                    if SalesLine.GetBySystemId(RelItemOutput."Source SystemId") then begin
                        CreateReservationForProdOrderLineFromSales(SalesLine, LotNo, ProdOrderLine);
                    end;
                end;
        end;
    end;

    local procedure CreateReservationForProdOrderLineFromSales(
        var SalesLine: Record "Sales Line";
        var LotNo: Code[10];
        var ProdOrderLine: Record "Prod. Order Line")
    var
        ProdTrackingSpecification: Record "Tracking Specification";
        SalesTrackingSpecification: Record "Tracking Specification";
        ReservMgt: Codeunit "Reservation Management";
        ReservEntry: Record "Reservation Entry";
        LengthReservation: Codeunit "I4C Length Reservation";
        QtyNeededInBase: Decimal;
        QtyAvailable: Decimal;
        QtyToReserve: Decimal;
    begin

        SalesLine.CalcFields("Reserved Qty. (Base)");
        QtyNeededInBase := Abs(SalesLine."Quantity (Base)") - Abs(SalesLine."Reserved Qty. (Base)");
        QtyAvailable := ProdOrderLine."Remaining Qty. (Base)" - ProdOrderLine."Reserved Qty. (Base)";

        if QtyNeededInBase > QtyAvailable then
            QtyToReserve := QtyAvailable
        else
            QtyToReserve := QtyNeededInBase;

        if QtyToReserve = 0 then
            exit;

        SalesLine.SetReservationEntry(ReservEntry);

        ReservMgt.SetReservSource(SalesLine, Enum::"Transfer Direction".FromInteger(ReservEntry."Source Subtype"));
        ReservMgt.SetTrackingFromReservEntry(ReservEntry);

        InitTrackingSpecificationForProdOrderLine(ProdTrackingSpecification, ProdOrderLine, LotNo);

        ReservMgt.CreateReservation(
          ReservEntry.Description, 0D, 0, QtyToReserve, ProdTrackingSpecification);

    end;

    local procedure InitTrackingSpecificationForProdOrderLine(
        var TrackingSpecification: Record "Tracking Specification";
        var ProdOrderLine: Record "Prod. Order Line";
        var LotNo: Code[10])
    begin
        TrackingSpecification.InitTrackingSpecification(
                    Database::"Prod. Order Line",
                    ProdOrderLine.Status.AsInteger(),
                    ProdOrderLine."Prod. Order No.",
                    '',
                    ProdOrderLine."Line No.",
                    0,
                    ProdOrderLine."Variant Code",
                    ProdOrderLine."Location Code",
                    ProdOrderLine."Qty. per Unit of Measure");
        if LotNo <> '' then
            TrackingSpecification."Lot No." := LotNo;
    end;
}
