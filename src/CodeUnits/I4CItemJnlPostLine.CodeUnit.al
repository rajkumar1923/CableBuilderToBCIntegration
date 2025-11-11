codeunit 50102 "I4C Item Jnl.-Post Line Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Jnl.-Post line", 'OnPostOutputOnBeforePostItem', '', false, false)]
    local procedure OnPostOutputOnBeforePostItem(var ItemJournalLine: Record "Item Journal Line"; var ProdOrderLine: Record "Prod. Order Line"; var IsHandled: Boolean)
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
    begin

        Item.get(ItemJournalLine."Item No.");

        if not Item."I4C Is Length Item" then
            exit;

        if (ItemJournalLine."Entry Type" = "Item Ledger Entry Type"::Output) then begin
            Lengths.SetRange("Source Type", Database::"Prod. Order Line");
            Lengths.SetRange("source prod. order line", ItemJournalLine."Order Line No.");
            Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
            Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

            if Lengths.FindSet() then
                repeat
                    if Lengths.Post
                    and (Lengths."Status Receipt" = Lengths."Status Receipt"::Open) then
                        Lengths.Validate("Status Receipt", "I4C Length Status Receipt"::Received);
                    Lengths.Modify(false);
                until Lengths.NEXT() = 0;
        end

    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Jnl.-Post line", 'OnBeforeInsertItemLedgEntry', '', false, false)]
    local procedure OnBeforeInsertItemLedgEntry(var ItemLedgerEntry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line"; TransferItem: Boolean; OldItemLedgEntry: Record "Item Ledger Entry"; ItemJournalLineOrigin: Record "Item Journal Line")
    var
        ReservEntry: Record "Reservation Entry";
        DemandReservEntry: Record "Reservation Entry";
        Lengths: Record "I4C Lengths";
        DemandLength: Record "I4C Lengths";
    begin

        if (ItemJournalLine."Order Type" = ItemJournalLine."Order Type"::Production) and (ItemJournalLine."Entry Type" = ItemJournalLine."Entry Type"::Output) then begin
            Lengths.SetRange("Source Type", Database::"Prod. Order Line");
            Lengths.SetRange("source prod. order line", ItemJournalLine."Order Line No.");
            Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
            Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

            if Lengths.FindSet() then
                repeat
                    if Lengths.Post
                    and (Lengths."Status Receipt" = Lengths."Status Receipt"::Received) then begin

                        ReservEntry.Reset();
                        ReservEntry.SetRange("Source Ref. No.", ItemLedgerEntry."Entry No.");
                        ReservEntry.SetRange("Lot No.", Lengths."Lot No.");

                        if ReservEntry.FindSet() then begin
                            if DemandReservEntry.Get(ReservEntry."Entry No.", false) then begin
                                DemandLength.Reset();
                                DemandLength.SetRange("Reservation Entry No", DemandReservEntry."Entry No.");

                                if DemandLength.FindSet() then begin
                                    DemandLength.Validate("Status Issue", "I4C Length Status Issue"::ReservedPhysical);
                                    DemandLength.Modify(false);
                                end;
                            end;
                        end;
                    end;
                until Lengths.NEXT() = 0;
        end;

    end;


}
