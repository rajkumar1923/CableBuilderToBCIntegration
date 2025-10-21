codeunit 50114 "I4C Length Reservation"
{
    procedure CreateReservationForProdLineComponent(
        var ItemLedgerEntry: Record "Item Ledger Entry";
        var ProdOrderComponent: Record "Prod. Order Component")
    var
        TrackingSpecification: Record "Tracking Specification";
        ReservMgt: Codeunit "Reservation Management";
        ReservEntry: Record "Reservation Entry";
        QtyNeededInBase: Decimal;
        QtyAvailable: Decimal;
        QtyToReserve: Decimal;
    begin
        ProdOrderComponent.CalcFields("Reserved Qty. (Base)");
        QtyNeededInBase := Abs(ProdOrderComponent."Remaining Qty. (Base)") - Abs(ProdOrderComponent."Reserved Qty. (Base)");
        QtyAvailable := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";

        if QtyNeededInBase > QtyAvailable then
            QtyToReserve := QtyAvailable
        else
            QtyToReserve := QtyNeededInBase;

        if QtyToReserve = 0 then
            exit;

        ProdOrderComponent.SetReservationEntry(ReservEntry);

        ReservMgt.SetReservSource(ProdOrderComponent, Enum::"Transfer Direction".FromInteger(ReservEntry."Source Subtype"));
        ReservMgt.SetTrackingFromReservEntry(ReservEntry);

        TrackingSpecification.InitTrackingSpecification(
            DATABASE::"Item Ledger Entry", 0, '', '', 0, ItemLedgerEntry."Entry No.",
            ItemLedgerEntry."Variant Code", ItemLedgerEntry."Location Code", ItemLedgerEntry."Qty. per Unit of Measure");
        TrackingSpecification.CopyTrackingFromItemLedgEntry(ItemLedgerEntry);
        ReservMgt.CreateReservation(
          ReservEntry.Description, 0D, 0, QtyToReserve, TrackingSpecification);
    end;

    procedure CreateReservationEntryForSales(
    var ItemLedgerEntry: Record "Item Ledger Entry";
    var Length: Record "I4C Lengths";
    CreateReservation: Boolean)
    var
        SalesLine: Record "Sales Line";
        QtyToAssign: Decimal;
        TempReservationEntry: Record "Reservation Entry";
    begin
        SalesLine := GetSalesLineForLength(Length);

        QtyToAssign := CalculateQuantityToAssign(ItemLedgerEntry, Length, SalesLine);

        if QtyToAssign = 0 then
            exit;

        TempReservationEntry := BuildTempReservationEntry(ItemLedgerEntry);

        CreateReservationEntries(SalesLine, Length, ItemLedgerEntry, TempReservationEntry, QtyToAssign, CreateReservation);

        UpdateLengthWithReservation(Length, ItemLedgerEntry, TempReservationEntry, QtyToAssign);
    end;

    local procedure GetSalesLineForLength(Length: Record "I4C Lengths"): Record "Sales Line"
    var
        SalesLine: Record "Sales Line";
    begin
        SalesLine.GetBySystemId(Length."Source SystemId");
        exit(SalesLine);
    end;

    local procedure CalculateQuantityToAssign(
        var ItemLedgerEntry: Record "Item Ledger Entry";
        var Length: Record "I4C Lengths";
        var SalesLine: Record "Sales Line"): Decimal;
    var
        AvailableQty: Decimal;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
    begin
        ItemLedgerEntry.CalcFields("Reserved Quantity");
        AvailableQty := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";

        if (AvailableQty = Length.GetLengthActualInBaseUnits()) or
           (AvailableQty > Length.GetOverDeliveryValueInBaseUnits()) then
            exit(Length."Length Actual")

        else if (AvailableQty >= Length.GetUnderDeliveryValueInBaseUnits()) then
            exit(UnitOfMeasureManagement.CalcQtyFromBase(
                                                        SalesLine."No.",
                                                        SalesLine."Variant Code",
                                                        SalesLine."Unit of Measure Code",
                                                        AvailableQty,
                                                        SalesLine."Qty. per Unit of Measure"))
        else
            exit(0);
    end;

    local procedure BuildTempReservationEntry(ItemLedgerEntry: Record "Item Ledger Entry"): Record "Reservation Entry"
    var
        TempReservationEntry: Record "Reservation Entry";
    begin
        TempReservationEntry."Lot No." := ItemLedgerEntry."Lot No.";
        TempReservationEntry."Serial No." := ItemLedgerEntry."Serial No.";
        TempReservationEntry."Location Code" := ItemLedgerEntry."Location Code";

        exit(TempReservationEntry);
    end;

    local procedure CreateReservationEntries(
        SalesLine: Record "Sales Line";
        var Length: Record "I4C Lengths";
        ItemLedgerEntry: Record "Item Ledger Entry";
        var TempReservationEntry: Record "Reservation Entry";
        QtyToAssign: Decimal;
        CreateReservation: Boolean)
    var
        QtyToAssignBase: Decimal;
        TempTrackingSpecification: Record "Tracking Specification" temporary;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        QtyToAssignBase := UnitOfMeasureManagement.CalcBaseQty(QtyToAssign, SalesLine."Qty. per Unit of Measure");

        CreateReservEntry.CreateReservEntryFor(
            Database::"Sales Line",
            SalesLine."Document Type".AsInteger(),
            SalesLine."Document No.",
            '',
            0,
            SalesLine."Line No.",
            SalesLine."Qty. per Unit of Measure",
            QtyToAssign,
            QtyToAssignBase,
            TempReservationEntry);

        if CreateReservation then begin
            TempTrackingSpecification.InitTrackingSpecification(
                Database::"Item Ledger Entry",
                0,
                '',
                '',
                0,
                ItemLedgerEntry."Entry No.",
                ItemLedgerEntry."Variant Code",
                ItemLedgerEntry."Location Code",
                ItemLedgerEntry."Qty. per Unit of Measure");
            TempTrackingSpecification.CopyTrackingFromItemLedgEntry(ItemLedgerEntry);

            CreateReservEntry.CreateReservEntryFrom(TempTrackingSpecification);

            CreateReservEntry.CreateEntry(
                Length."Item No.",
                SalesLine."Variant Code",
                SalesLine."Location Code",
                SalesLine.Description,
                0D,
                SalesLine."Shipment Date",
                0,
                Enum::"Reservation Status"::Reservation);
        end else begin
            CreateReservEntry.CreateEntry(
                Length."Item No.",
                SalesLine."Variant Code",
                SalesLine."Location Code",
                SalesLine.Description,
                0D,
                SalesLine."Shipment Date",
                0,
                Enum::"Reservation Status"::Surplus);
        end;
 
        CreateReservEntry.GetLastEntry(TempReservationEntry);
    end;

    local procedure UpdateLengthWithReservation(
        var Length: Record "I4C Lengths";
        ItemLedgerEntry: Record "Item Ledger Entry";
        TempReservationEntry: Record "Reservation Entry";
        QtyToAssign: Decimal)
    begin
        Length."Lot No." := ItemLedgerEntry."Lot No.";
        Length.Validate("Length Actual", QtyToAssign);
        Length."Reservation Entry No" := TempReservationEntry."Entry No.";
        Length."Status Issue" := "I4C Length Status Issue"::Reserved;
        Length."Is Cutting Required" := Length.IsCuttingRequired();
        Length.Modify(false);
    end;

    procedure CancelReservation(var Length: Record "I4C Lengths")
    var
        ReservEntry: Record "Reservation Entry";
    begin
        if Length.FindReservEntry(ReservEntry) then begin
            ReservEngineMgt.CloseReservEntry(ReservEntry, false, false);

            if ReservEntry.Get(ReservEntry."Entry No.", not ReservEntry.Positive) then
                ReservEngineMgt.CloseSurplusTrackingEntry(ReservEntry);


            Length."Lot No." := '';
            Length."Reservation Entry No" := 0;
            Length.Validate("Length Actual", Length."Length In order Unit");
            Length."Status Issue" := "I4C Length Status Issue"::Open;
            Length."Is Cutting Required" := false;

            Length.Modify(true);

            Commit();
        end;
    end;

    procedure AutoReserveUnassignedLengths(
        var Length: Record "I4C Lengths"
    )
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
        Item: Record Item;
    begin
        if Length."Lot No." <> '' then
            exit;

        Item := Length.GetItem();

        Length.CalcFields("Location Code");

        ItemLedgerEntry.SetRange("Item No.", Length."Item No.");
        ItemLedgerEntry.FindLinesWithItemToPlan(Item, false);
        ItemLedgerEntry.SetRange("Location Code", Length."Location Code");

        ItemLedgerEntry.SetFilter("Remaining Quantity", '>=%1', length.GetUnderDeliveryValueInBaseUnits());

        if ItemLedgerEntry.FindSet() then
            repeat
                //QtyAvailable := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";
                ItemLedgerEntry.CalcFields("Reserved Quantity");

                if ItemLedgerEntry."Reserved Quantity" = 0 then begin
                    // Reserve available quantity
                    CreateReservationEntryForSales(ItemLedgerEntry, Length, true);

                    break;
                end;
            until ItemLedgerEntry.Next() = 0;
    end;

    var
        ReservEngineMgt: Codeunit "Reservation Engine Mgt.";

}