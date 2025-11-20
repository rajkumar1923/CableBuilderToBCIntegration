codeunit 50102 "I4C Item Jnl.-Post Line Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Jnl.-Post line", 'OnAfterPostItemJnlLine', '', false, false)]
    local procedure OnAfterPostItemJnlLine(var ItemJournalLine: Record "Item Journal Line"; ItemLedgerEntry: Record "Item Ledger Entry"; var ValueEntryNo: Integer; var InventoryPostingToGL: Codeunit "Inventory Posting To G/L"; CalledFromAdjustment: Boolean; CalledFromInvtPutawayPick: Boolean; var ItemRegister: Record "Item Register"; var ItemLedgEntryNo: Integer; var ItemApplnEntryNo: Integer; var WhseJnlRegisterLine: Codeunit "Whse. Jnl.-Register Line")
    var
        Item: Record Item;
        LedgerEntryPostHndlr: Codeunit "I4C Ledger Entry Post Hdlr";
    begin
        Item.Get(ItemJournalLine."Item No.");

        if not Item."I4C Is Length Item" then
            exit;

        LedgerEntryPostHndlr.UpdateLengthStatus(ItemLedgerEntry, ItemJournalLine);
    end;
}
