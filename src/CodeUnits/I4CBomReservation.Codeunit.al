codeunit 50143 "I4C Bom reservation"
{
    procedure CreateReservationEntryForAssemblyLine(
    var ItemLedgerEntry: Record "Item Ledger Entry";
    var AssemblyLine: Record "Assembly Line";
    var ReservQuantity: Decimal)
    var
        QtyToAssignBase: Decimal;
        ReservQuantityBase: Decimal;
        TempReservationEntry: Record "Reservation Entry";
    begin

        ReservQuantityBase := AssemblyLine.CalcBaseQty(ReservQuantity, AssemblyLine.FieldCaption(Quantity), AssemblyLine.FieldCaption("Quantity (Base)"));
        QtyToAssignBase := CalculateQuantityToAssign(ItemLedgerEntry, ReservQuantityBase);

        if QtyToAssignBase = 0 then
            exit;

        TempReservationEntry := BuildTempReservationEntry(ItemLedgerEntry);

        CreateReservationEntries(AssemblyLine, ItemLedgerEntry, TempReservationEntry, QtyToAssignBase, ReservQuantity);
    end;

    procedure CreateReservationEntryForAssemblyLineUsingSupplyRec(
    var SupplyRec: Record "I4C Supply";
    var AssemblyLine: Record "Assembly Line";
    var ReservQuantity: Decimal)
    var
        QtyToAssignBase: Decimal;
        ReservQuantityBase: Decimal;
        TempReservationEntry: Record "Reservation Entry";
    begin

        ReservQuantityBase := AssemblyLine.CalcBaseQty(ReservQuantity, AssemblyLine.FieldCaption(Quantity), AssemblyLine.FieldCaption("Quantity (Base)"));
        QtyToAssignBase := CalculateQuantityToAssignUsingSupplyRec(SupplyRec, ReservQuantityBase);

        if QtyToAssignBase = 0 then
            exit;

        TempReservationEntry := BuildTempReservationEntryUsingSupplyRec(SupplyRec);

        CreateReservationEntriesUsingSupplyRec(AssemblyLine, SupplyRec, TempReservationEntry, QtyToAssignBase, ReservQuantity);
    end;

    local procedure CalculateQuantityToAssignUsingSupplyRec(
        var SupplyRec: Record "I4C Supply";
        var QtyToAssignBase: Decimal): Decimal;
    var
        AvailableQty: Decimal;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        AvailableQty := LengthReservation.GetQtyAvailableBaseFromSupply(SupplyRec);

        if (AvailableQty >= QtyToAssignBase) then
            exit(QtyToAssignBase)
        else
            exit(AvailableQty);
    end;

    local procedure BuildTempReservationEntryUsingSupplyRec(var SupplyRec: Record "I4C Supply"): Record "Reservation Entry"
    var
        TempReservationEntry: Record "Reservation Entry";
    begin
        TempReservationEntry."Lot No." := SupplyRec."Lot No.";
        TempReservationEntry."Location Code" := SupplyRec."Location Code";
        exit(TempReservationEntry);
    end;

    local procedure CreateReservationEntriesUsingSupplyRec(
        AssemblyLine: Record "Assembly Line";
        var SupplyRec: Record "I4C Supply";
        var TempReservationEntry: Record "Reservation Entry";
        QtyToAssignBase: Decimal;
        ReservQuantity: Decimal)
    var
        TempTrackingSpecification: Record "Tracking Specification" temporary;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
        CreateReservEntry: Codeunit "Create Reserv. Entry";
        AssemblyLineReserve: Codeunit "Assembly Line-Reserve";
        LengthReservation: Codeunit "I4C Length Reservation";
    begin

        LengthReservation.InitTrackingSpecificationFromSupply(TempTrackingSpecification, SupplyRec);


        AssemblyLineReserve.SetBinding("Reservation Binding"::"Order-to-Order");
        AssemblyLineReserve.CreateReservationSetFrom(TempTrackingSpecification);

        AssemblyLineReserve.CreateReservation(AssemblyLine, TempReservationEntry.Description, 0D, ReservQuantity, QtyToAssignBase, TempReservationEntry);
    end;

    local procedure CalculateQuantityToAssign(
        var ItemLedgerEntry: Record "Item Ledger Entry";
        var QtyToAssignBase: Decimal): Decimal;
    var
        AvailableQty: Decimal;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
    begin
        ItemLedgerEntry.CalcFields("Reserved Quantity");
        AvailableQty := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";

        if (AvailableQty >= QtyToAssignBase) then
            exit(QtyToAssignBase)
        else
            exit(AvailableQty);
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
        AssemblyLine: Record "Assembly Line";
        ItemLedgerEntry: Record "Item Ledger Entry";
        var TempReservationEntry: Record "Reservation Entry";
        QtyToAssignBase: Decimal;
        ReservQuantity: Decimal)
    var
        TempTrackingSpecification: Record "Tracking Specification" temporary;
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
        CreateReservEntry: Codeunit "Create Reserv. Entry";
        AssemblyLineReserve: Codeunit "Assembly Line-Reserve";
    begin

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


        AssemblyLineReserve.SetBinding("Reservation Binding"::"Order-to-Order");
        AssemblyLineReserve.CreateReservationSetFrom(TempTrackingSpecification);

        AssemblyLineReserve.CreateReservation(AssemblyLine, ItemLedgerEntry.Description, ItemLedgerEntry."Document Date", ReservQuantity, QtyToAssignBase, TempReservationEntry);
    end;
}