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
        Supply.Reset();
        if Supply.FindLast() then
            NextSupplyEntryNo := Supply."Entry No.";

        PopulateSupplyFromItemLedgerEntries(NextSupplyEntryNo, Supply, Item, Location);
        PopulateSupplyFromReserveEntries(NextSupplyEntryNo, Supply, Item, Location, ShipmentDate);

        if not Item."I4C Is Length Item" then begin
            PopulateSupplyFromPurchaseLines(NextSupplyEntryNo, Supply, Item, Location, ShipmentDate);
            PopulateSupplyFromProductionLines(NextSupplyEntryNo, Supply, Item, Location, ShipmentDate);
            PopulateSupplyFromAssemblyOrders(NextSupplyEntryNo, Supply, Item, Location, ShipmentDate);
        end;
    end;

    procedure PopulateSupplyFromPurchaseLines(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10];
        ShipmentDate: Date)
    var
        PurchLines: Record "Purchase Line";
        OrderType: Text[40];
        LineQtyBase: Decimal;

        LineUntrackedTotal: Decimal;        //Untracked means after removing the reservation qty of having lot's
        LineReservedDemand: Decimal;        //Reserved means qty reserved for the line
        LineAvailable: Decimal;
    begin
        PurchLines.Reset();
        PurchLines.FindLinesWithItemToPlan(Item, PurchLines."Document Type"::Order);
        PurchLines.SetRange("Location Code", Location);
        PurchLines.SetFilter("Expected Receipt Date", '..%1', ShipmentDate);

        if PurchLines.FindSet() then begin
            repeat
                LineQtyBase := PurchLines."Quantity (Base)";

                CalcLineUntrackAndReservedQty(
                    Database::"Purchase Line",
                    PurchLines."Document Type".AsInteger(),
                    PurchLines."Document No.",
                    PurchLines."Line No.",
                    '',                                     // SourceBatchName
                    0,                                      // SourceProdOrderLine
                    '',                                     // LotNo (all lots)
                    LineQtyBase,
                    LineUntrackedTotal,
                    LineReservedDemand);

                if LineUntrackedTotal = 0 then
                    continue;

                LineAvailable := LineUntrackedTotal - LineReservedDemand;
                if LineAvailable < 0 then
                    LineAvailable := 0;

                Supply.InsertSupply(
                    GetNextSupplyEntryNo(NextSupplyEntryNo),
                    PurchLines.TableCaption,                // Order Type 
                    PurchLines."Document No.",              // Document No
                    Database::"Purchase Line",              // Source Type
                    PurchLines."Document Type".AsInteger(), // Source Subtype
                    PurchLines."Document No.",              // Source ID
                    PurchLines."Line No.",                  // Source Ref. No.
                    '',                                     // Source Batch Name
                    0,                                      // Source Prod. Order Line
                    Item."No.",                             // Item No.
                    '',                                     // Lot No. (this row is aggregated per line, lots shown by reserv/ILE)
                    Location,                               // Location Code
                    '',                                     // Variant Code
                    PurchLines."Qty. per Unit of Measure",  // Qty per UOM (we're in base)
                    LineUntrackedTotal,                     // Remaining / Total for this line
                    LineReservedDemand,                     // Reserved
                    LineAvailable                           // Available
                );
            until PurchLines.Next() = 0;
        end;
    end;

    procedure PopulateSupplyFromProductionLines(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10];
        ShipmentDate: Date)
    var
        ProdOrderLines: Record "Prod. Order Line";
        LineQtyBase: Decimal;

        LineUntrackedTotal: Decimal;
        LineReservedDemand: Decimal;
        LineAvailable: Decimal;
    begin
        ProdOrderLines.Reset();
        ProdOrderLines.FindLinesWithItemToPlan(Item, false);
        ProdOrderLines.SetRange("Location Code", Location);
        ProdOrderLines.SetFilter("Due Date", '..%1', ShipmentDate);

        if ProdOrderLines.FindSet() then begin
            repeat
                LineQtyBase := ProdOrderLines."Remaining Qty. (Base)";

                CalcLineUntrackAndReservedQty(
                    Database::"Prod. Order Line",
                    ProdOrderLines.Status.AsInteger(),
                    ProdOrderLines."Prod. Order No.",
                    0,
                    '',                                     // SourceBatchName
                    ProdOrderLines."Line No.",              // SourceProdOrderLine
                    '',                                     // LotNo (all lots)
                    LineQtyBase,
                    LineUntrackedTotal,
                    LineReservedDemand);

                if LineUntrackedTotal = 0 then
                    continue;

                LineAvailable := LineUntrackedTotal - LineReservedDemand;
                if LineAvailable < 0 then
                    LineAvailable := 0;


                Supply.InsertSupply(
                    GetNextSupplyEntryNo(NextSupplyEntryNo),
                    ProdOrderLines.TableCaption,                    // Order Type text
                    ProdOrderLines."Prod. Order No.",               // Document No
                    Database::"Prod. Order Line",                   // Source Type
                    ProdOrderLines."Status".AsInteger(),            // Source Subtype
                    ProdOrderLines."Prod. Order No.",               // Source ID
                    0,                                              // Source Ref. No.
                    '',                                             // Source Batch Name
                    ProdOrderLines."Line No.",                      // Source Prod. Order Line
                    Item."No.",                                     // Item No.
                    '',                                             // Lot No. 
                    Location,                                       // Location Code
                    '',                                             // Variant Code
                    ProdOrderLines."Qty. per Unit of Measure",      // Qty per UOM (we're in base)
                    LineUntrackedTotal,                             // Remaining / Total for this line
                    LineReservedDemand,                             // Reserved
                    LineAvailable                                   // Available
                );
            until ProdOrderLines.Next() = 0;
        end;
    end;

    procedure PopulateSupplyFromAssemblyOrders(
        var NextSupplyEntryNo: Integer;
        var Supply: Record "I4C Supply" temporary;
        Item: Record Item;
        Location: Code[10];
        ShipmentDate: Date)
    var
        AsmOrders: Record "Assembly Header";
        LineQtyBase: Decimal;

        LineUntrackedTotal: Decimal;
        LineReservedDemand: Decimal;
        LineAvailable: Decimal;
    begin
        AsmOrders.Reset();
        AsmOrders.FindItemToPlanLines(Item, AsmOrders."Document Type"::Order);
        AsmOrders.SetRange("Location Code", Location);
        AsmOrders.SetFilter("Due Date", '..%1', ShipmentDate);

        if AsmOrders.FindSet() then begin
            repeat
                LineQtyBase := AsmOrders."Remaining Quantity (Base)";

                CalcLineUntrackAndReservedQty(
                    Database::"Assembly Header",
                    AsmOrders."Document Type".AsInteger(),  // Source Subtype
                    AsmOrders."No.",                        // Source ID
                    0,                                      // Source Ref. No. (header)
                    '',                                     // SourceBatchName
                    0,                                      // SourceProdOrderLine
                    '',                                     // LotNo (all lots)
                    LineQtyBase,
                    LineUntrackedTotal,
                    LineReservedDemand);

                if LineUntrackedTotal = 0 then
                    continue;

                LineAvailable := LineUntrackedTotal - LineReservedDemand;
                if LineAvailable < 0 then
                    LineAvailable := 0;

                Supply.InsertSupply(
                    GetNextSupplyEntryNo(NextSupplyEntryNo),
                    AsmOrders.TableCaption,                 // Order Type text
                    AsmOrders."No.",                        // Document No
                    Database::"Assembly Header",            // Source Type
                    AsmOrders."Document Type".AsInteger(),  // Source Subtype
                    AsmOrders."No.",                        // Source ID
                    0,                                      // Source Ref. No.
                    '',                                     // Source Batch Name
                    0,                                      // Source Prod. Order Line
                    Item."No.",                             // Item No.
                    '',                                     // Lot No.
                    Location,                               // Location Code
                    '',                                     // Variant Code
                    AsmOrders."Qty. per Unit of Measure",   // Qty per UOM (base)
                    LineUntrackedTotal,                     // Remaining / Total
                    LineReservedDemand,                     // Reserved
                    LineAvailable);                         // Available
            until AsmOrders.Next() = 0;
        end;
    end;

    procedure CalcLineUntrackAndReservedQty(
        SourceType: Integer;
        SourceSubtype: Integer;
        SourceID: Code[20];
        SourceRefNo: Integer;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer;
        LotNo: Code[50];
        LineQtyBase: Decimal;
        var LineUntrackedTotal: Decimal;
        var LineReservedDemand: Decimal)
    var
        SurplusReservEntry: Record "Reservation Entry";
        DemandReservEntry: Record "Reservation Entry";
        SurplusQty: Decimal;
        DemandReservedQty: Decimal;
    begin
        // 1) Surplus reservations (tracked inbound)
        SurplusQty := 0;
        SurplusReservEntry.I4CFilterSurplusEntries(
            SourceType,
            SourceSubtype,
            SourceID,
            SourceRefNo,
            false,
            SourceBatchName,
            SourceProdOrderLine,
            LotNo); // LotNo = '' → no lot filter 

        SurplusReservEntry.CalcSums("Quantity (Base)");
        SurplusQty := SurplusReservEntry."Quantity (Base)";

        // 2) Demand reservations (status = Reservation) for the same source keys
        DemandReservEntry.Reset();
        DemandReservEntry.CopyFilters(SurplusReservEntry);
        DemandReservEntry.SetRange("Reservation Status", DemandReservEntry."Reservation Status"::Reservation);
        if DemandReservEntry.FindSet() then begin
            repeat
                DemandReservedQty += DemandReservEntry."Quantity (Base)";
            until DemandReservEntry.Next() = 0;
        end;
        // DemandReservEntry.CalcSums("Quantity (Base)");

        // DemandReservedQty := DemandReservEntry."Quantity (Base)";

        // 3) Split line quantity
        LineUntrackedTotal := LineQtyBase - SurplusQty;
        if LineUntrackedTotal < 0 then
            LineUntrackedTotal := 0;

        LineReservedDemand := DemandReservedQty;
        if LineReservedDemand > LineUntrackedTotal then
            LineReservedDemand := LineUntrackedTotal;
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
            OrderType := Format(ItemLedgerEntry."Order Type", 0, 1)
        else begin
            if ItemLedgerEntry."Document Type" <> ItemLedgerEntry."Document Type"::" " then
                OrderType := Format(ItemLedgerEntry."Document Type", 0, 1)
            else
                OrderType := Format(ItemLedgerEntry."Entry Type", 0, 1);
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
