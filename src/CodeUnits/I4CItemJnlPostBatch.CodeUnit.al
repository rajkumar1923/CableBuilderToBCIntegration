codeunit 50102 "I4C Item Jnl.-Post Batch Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Item Jnl.-Post Batch", 'OnPostLinesBeforePostWhseJnlLine', '', false, false)]
    local procedure OnPostLinesBeforePostWhseJnlLine(
     var ItemJournalLine: Record "Item Journal Line";
     CommitIsSuppressed: Boolean)
    var
        Lengths: Record "I4C Lengths";
    begin

        if (ItemJournalLine."Source Code" = 'PRODORDER')
        and (ItemJournalLine."Entry Type" = "Item Ledger Entry Type"::Output) then begin
            Lengths.SetRange("Source Type", Database::"Prod. Order Line");
            Lengths.SetRange("source prod. order line", ItemJournalLine."Order Line No.");
            Lengths.SetRange("Source ID", ItemJournalLine."Order No.");
            Lengths.SetRange("Lot No.", ItemJournalLine."Lot No.");

            if Lengths.FindSet() then
                repeat
                    Lengths.Validate("Status Receipt", "I4C Length Status Receipt"::Received);
                    Lengths.Modify(false);
                until Lengths.NEXT() = 0;
        end

    end;




}
