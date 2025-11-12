codeunit 50102 "I4C Item Jnl.-Post Line Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Jnl.-Post line", 'OnAfterInsertItemLedgEntry', '', false, false)]
    local procedure OnAfterInsertItemLedgEntry(var ItemLedgerEntry: Record "Item Ledger Entry"; ItemJournalLine: Record "Item Journal Line"; var ItemLedgEntryNo: Integer; var ValueEntryNo: Integer; var ItemApplnEntryNo: Integer; GlobalValueEntry: Record "Value Entry"; TransferItem: Boolean; var InventoryPostingToGL: Codeunit "Inventory Posting To G/L"; var OldItemLedgerEntry: Record "Item Ledger Entry")
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
        LedgerEntryPostHndlr: Codeunit "I4C Ledger Entry Post Hdlr";
    begin
        Item.Get(ItemJournalLine."Item No.");

        if not Item."I4C Is Length Item" then
            exit;
        LedgerEntryPostHndlr.UpdateLengthStatus(ItemLedgerEntry, ItemJournalLine);
    end;

}
