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




}
