codeunit 50132 "I4C Supply Population Mgt"
{
    procedure PopulateSupply(
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10];
        ShipmentDate: Date)
    var
        NextSupplyEntryNo: Integer;
    begin
        PopulateSupplyFromItemLedgerEntries(NextSupplyEntryNo, Supply, Item, Location);
        PopulateSupplyFromReserveEntries(NextSupplyEntryNo, Supply, Item, Location, ShipmentDate);
    end;

    procedure PopulateSupplyFromItemLedgerEntries(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10])
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin
        ItemLedgerEntry.Reset();
        ItemLedgerEntry.FindLinesWithItemToPlan(Item, false);
        ItemLedgerEntry.SetFilter("Location Code", Location);
        ItemLedgerEntry.SetFilter("Remaining Quantity", '>0');

        if ItemLedgerEntry.FindSet(false) then begin
            repeat
                InsertSupplyFromItemLedger(NextSupplyEntryNo, Supply, ItemLedgerEntry);
            until ItemLedgerEntry.Next() = 0
        end;
    end;

    procedure InsertSupplyFromItemLedger(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        ItemLedgerEntry: Record "Item Ledger Entry")
    var
        OrderType: Text[40];
    begin
        if ItemLedgerEntry."Entry Type" = ItemLedgerEntry."Entry Type"::Output then
            OrderType := Format(ItemLedgerEntry."Order Type", 0 , 1)
        else begin
            if ItemLedgerEntry."Document Type" <> ItemLedgerEntry."Document Type"::" " then
                OrderType := Format(ItemLedgerEntry."Document Type", 0 , 1)
            else    
                OrderType := Format(ItemLedgerEntry."Entry Type", 0 , 1);
        end;

        ItemLedgerEntry.CalcFields("Reserved Quantity");

        Supply.InsertSupply(
            GetNextSupplyEntryNo(NextSupplyEntryNo), 
            OrderType, 
            ItemLedgerEntry."Document No.", 
            Database::"Item Ledger Entry", 
            0, 
            '', 
            ItemLedgerEntry."Entry No.", 
            '', 
            0,
            ItemLedgerEntry."Item No.", 
            ItemLedgerEntry."Lot No.", 
            ItemLedgerEntry."Location Code", 
            ItemLedgerEntry."Variant Code", 
            ItemLedgerEntry."Qty. per Unit of Measure", 
            ItemLedgerEntry."Remaining Quantity", 
            ItemLedgerEntry."Reserved Quantity", 
            ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity");
    end;

    local procedure GetNextSupplyEntryNo(
        var NextSupplyEntryNo: Integer): Integer
    begin
        NextSupplyEntryNo += 1;

        exit(NextSupplyEntryNo);
    end;

    procedure InsertSupplyFromReservEntry(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        ReservEntry: Record "Reservation Entry")
    var
        TotalQty: Decimal;
        ReservedQty: Decimal;
        AvailableQty: Decimal;
    begin
        Supply.ComputeQuantitiesFromReservEntry(ReservEntry, TotalQty, ReservedQty, AvailableQty);
    
        Supply.InsertSupply(
            GetNextSupplyEntryNo(NextSupplyEntryNo), 
            ReservEntry.I4CGetSourceTypeCaption(), 
            ReservEntry."Source ID", 
            ReservEntry."Source Type", 
            ReservEntry."Source Subtype", 
            ReservEntry."Source ID", 
            ReservEntry."Source Ref. No.",
            ReservEntry."Source Batch Name", 
            ReservEntry."Source Prod. Order Line",
            ReservEntry."Item No.", 
            ReservEntry."Lot No.", 
            ReservEntry."Location Code", 
            ReservEntry."Variant Code", 
            ReservEntry."Qty. per Unit of Measure", 
            TotalQty, 
            ReservedQty, 
            AvailableQty);
    end;

    procedure PopulateSupplyFromReserveEntries(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10];
        ShipmentDate: Date)
    var
        ReservEntry: Record "Reservation Entry";
    begin       
        ReservEntry.SetRange("Item No.", Item."No.");
        ReservEntry.SetRange("Location Code", Location);
        ReservEntry.SetFilter("Source Type", '%1|%2|%3',
            DATABASE::"Purchase Line",
            DATABASE::"Prod. Order Line",
            DATABASE::"Assembly Header");

        ReservEntry.SetRange(ReservEntry."Reservation Status", ReservEntry."Reservation Status"::Surplus);
        ReservEntry.SetRange(Positive, true);
        ReservEntry.SetFilter("Expected Receipt Date", '..%1', ShipmentDate);

        if ReservEntry.FindSet(false) then begin
            repeat
                InsertSupplyFromReservEntry(NextSupplyEntryNo, Supply, ReservEntry);
            until ReservEntry.Next() = 0;
        end;
    end;
}
