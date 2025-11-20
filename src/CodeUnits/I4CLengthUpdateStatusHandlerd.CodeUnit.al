codeunit 50104 "I4C Ledger Entry Post Hdlr"
{
    procedure UpdateLengthStatus(Itemledgerentry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
    begin
        Item.get(ItemJournalLine."Item No.");

        if not Item."I4C Is Length Item" then
            exit;

        case Itemledgerentry."Entry Type" of
            Itemledgerentry."Entry Type"::Output:
                begin
                    UpdateLengthStatusForProduction(Itemledgerentry, ItemJournalLine);
                end;
            Itemledgerentry."Entry Type"::Transfer:
                begin
                    UpdateLengthStatusForTrasnfer(Itemledgerentry, ItemJournalLine);
                end;
            Itemledgerentry."Entry Type"::Sale:
                begin
                    UpdateLengthStatusForSales(Itemledgerentry, ItemJournalLine);
                end;
            Itemledgerentry."Entry Type"::"Assembly Output":
                begin
                    UpdateLengthStatusForAssemblyOrder(Itemledgerentry, ItemJournalLine);
                end;
            Itemledgerentry."Entry Type"::Purchase:
                begin
                    UpdateLengthStatusForPurchase(Itemledgerentry, ItemJournalLine);
                end;
        end;

    end;

    local procedure UpdateLengthStatusForProduction(Itemledgerentry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
    begin
        Lengths.SetRange("Source Type", Database::"Prod. Order Line");
        Lengths.SetRange("source prod. order line", ItemJournalLine."Order Line No.");
        Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
        Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

        if Lengths.FindSet() then
            repeat
                if Lengths.Post
                and (Lengths."Status Receipt" = Lengths."Status Receipt"::Open) then begin
                    Lengths.Validate("Status Receipt", "I4C Length Status Receipt"::Received);
                    Lengths.Modify(false);
                end;
            until Lengths.NEXT() = 0;

        updateRelatedDemandLengthStatus(ItemledgerEntry, ItemJournalLine, Lengths);
    end;

    local procedure UpdateLengthStatusForPurchase(Itemledgerentry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
        PurchRctHeader: Record "Purch. Rcpt. Header";
    begin
        case Itemledgerentry."Document Type" of
            Itemledgerentry."Document Type"::"Purchase Receipt":
                begin
                    if PurchRctHeader.get(ItemledgerEntry."Document No.") then begin
                        Lengths.SetRange("Source Type", Database::"Purchase Line");
                        Lengths.SetRange("Source ID", PurchRctHeader."Order No.");
                        Lengths.SetRange("Lot No.", Itemledgerentry."Lot No.");
                        Lengths.SetRange("Item No.", Itemledgerentry."Item No.");

                        if Lengths.FindSet() then
                            repeat
                                if Lengths.Post
                                and (Lengths."Status Receipt" = Lengths."Status Receipt"::Open) then begin
                                    Lengths.Validate("Status Receipt", "I4C Length Status Receipt"::Received);
                                    Lengths.Modify(false);
                                end;
                            until Lengths.NEXT() = 0;

                        updateRelatedDemandLengthStatus(ItemledgerEntry, ItemJournalLine, Lengths);
                    end;
                end;
            Itemledgerentry."Document Type"::"Purchase Invoice":
                begin
                    //add code for purchase invoice
                end;
        end;

    end;

    local procedure UpdateLengthStatusForAssemblyOrder(Itemledgerentry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
    begin
        Lengths.SetRange("Source Type", Database::"Assembly Header");
        Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
        Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");
        Lengths.SetRange(Post, true);

        if Lengths.FindSet() then
            if (Lengths."Status Receipt" = Lengths."Status Receipt"::Open) then begin
                Lengths.Validate("Status Receipt", "I4C Length Status Receipt"::Received);
                Lengths.Modify(false);
            end;

        updateRelatedDemandLengthStatus(ItemledgerEntry, ItemJournalLine, Lengths);
    end;

    local procedure UpdateLengthStatusForTrasnfer(ItemLedgerEntry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
    begin

        case ItemLedgerEntry."Document Type" of
            ItemLedgerEntry."Document Type"::"Transfer Shipment":
                begin
                    Lengths.SetRange("Source Type", Database::"Transfer Line");
                    Lengths.SetRange("Source Ref. No.", ItemLedgerEntry."Order Line No.");
                    Lengths.SetRange("Source ID", ItemLedgerEntry."Order No.");
                    Lengths.SetRange("Lot No.", ItemLedgerEntry."Lot No.");

                    if Lengths.FindSet() then
                        repeat
                            if (Lengths."Status Issue".AsInteger() < Lengths."Status Issue"::Shipped.AsInteger())
                            and (ItemLedgerEntry."Location Code" = Lengths.GetLocationCode())
                            and (ItemLedgerEntry.Quantity < 0) then begin
                                Lengths.Validate("Status Issue", "I4C Length Status Issue"::Shipped);
                                lengths.Post := false;
                                Lengths.Modify(false);
                            end
                            else if (Lengths."Status Issue" = Lengths."Status Issue"::Shipped) //Undo shipment
                            and (ItemLedgerEntry."Location Code" = Lengths.GetLocationCode())
                            and (ItemLedgerEntry.Quantity > 0) then begin
                                Lengths.Validate("Status Issue", "I4C Length Status Issue"::Open);
                                lengths.Validate("Lot No.", ''); //clear lot no on undo shipment
                                Lengths.Modify(false);
                            end;
                        until Lengths.NEXT() = 0;
                end;

            ItemLedgerEntry."Document Type"::"Transfer Receipt":
                begin
                    Lengths.SetRange("Source Type", Database::"Transfer Line");
                    Lengths.SetRange("Source Ref. No.", ItemJournalLine."Order Line No.");
                    Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
                    Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

                    if Lengths.FindSet() then
                        repeat
                            if (Lengths."Status Issue" = Lengths."Status Issue"::Shipped) then begin
                                Lengths.Validate("Status Issue", "I4C Length Status Issue"::Sold);
                                Lengths.Modify(false);
                            end;
                        until Lengths.NEXT() = 0;
                    //updateRelatedDemandLengthStatus(ItemledgerEntry, ItemJournalLine, Lengths);
                end;
            ItemLedgerEntry."Document Type"::"Direct Transfer":
                begin
                    begin
                        Lengths.SetRange("Source Type", Database::"Transfer Line");
                        Lengths.SetRange("Source Ref. No.", ItemJournalLine."Order Line No.");
                        Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
                        Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

                        if Lengths.FindSet() then
                            repeat
                                if (Lengths."Status Issue".AsInteger() < Lengths."Status Issue"::Shipped.AsInteger()) then
                                    Lengths.Validate("Status Issue", "I4C Length Status Issue"::Sold);
                                Lengths.Modify(false);
                            until Lengths.NEXT() = 0;
                    end;
                    //updateRelatedDemandLengthStatus(ItemledgerEntry, ItemJournalLine, Lengths);
                end;
        end;
    end;

    local procedure UpdateLengthStatusForSales(ItemledgerEntry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line")
    var
        Lengths: Record "I4C Lengths";
        Salesline: Record "Sales Line";
        IsLengthItem: Boolean;
        SalesShptLine: Record "Sales Shipment Line";
        SalesInvLine: Record "Sales Invoice Line";
        SalesShipmentHeader: Record "Sales Shipment Header";
        Item: Record Item;
    begin

        case ItemledgerEntry."Document Type" of
            ItemledgerEntry."Document Type"::"Sales Shipment":
                begin
                    if SalesShipmentHeader.get(ItemledgerEntry."Document No.") then begin
                        Lengths.SetRange("Source Type", Database::"Sales Line");
                        Lengths.SetRange("Source ID", SalesShipmentHeader."Order No.");
                        Lengths.SetRange("Lot No.", ItemledgerEntry."Lot No.");
                        Lengths.SetRange("Item No.", Itemledgerentry."Item No.");
                        Lengths.SetRange(Post, true);

                        if Lengths.FindSet() then begin
                            Lengths."Reservation Entry No" := 0;
                            Lengths."Status Issue" := "I4C Length Status Issue"::Shipped;
                            Lengths.Modify(false);
                        end;
                    end;
                end;

            ItemledgerEntry."Document Type"::"Sales Invoice":
                begin
                    //add code for sales invoice
                end;
        end;

    end;

    procedure updateRelatedDemandLengthStatus(
        ItemledgerEntry: Record "Item Ledger Entry";
        Itemjournalline: Record "Item Journal Line";
        Length: Record "I4C Lengths")
    var
        ReservEntry: Record "Reservation Entry";
        DemandReservEntry: Record "Reservation Entry";
        DemandLength: Record "I4C Lengths";
    begin

        if (Length."Status Receipt" = Length."Status Receipt"::Received) then begin

            ReservEntry.Reset();
            ReservEntry.SetRange("Source Ref. No.", ItemLedgerEntry."Entry No.");
            ReservEntry.SetRange("Lot No.", Length."Lot No.");
            ReservEntry.SetRange(Positive, true);

            if ReservEntry.FindSet() then begin
                repeat
                    if DemandReservEntry.Get(ReservEntry."Entry No.", false) then begin
                        DemandLength.Reset();
                        DemandLength.SetRange("Source Type", DemandReservEntry."Source Type");
                        DemandLength.SetRange("Source ID", DemandReservEntry."Source ID");
                        DemandLength.SetRange("Lot No.", DemandReservEntry."Lot No.");
                        DemandLength.SetRange("Item No.", DemandReservEntry."Item No.");

                        if DemandLength.FindFirst() then begin
                            DemandLength.Validate("Status Issue", "I4C Length Status Issue"::ReservedPhysical);
                            DemandLength.Modify(false);
                        end;
                    end;
                until ReservEntry.Next() = 0;
            end;
        end;

    end;
}
