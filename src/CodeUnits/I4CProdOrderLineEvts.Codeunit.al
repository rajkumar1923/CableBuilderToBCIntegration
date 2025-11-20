codeunit 50118 "I4C Prod Order Line Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Prod. Order Line", 'OnAfterInsertEvent', '', true, false)]
    local procedure OnAfterInsertLine(var Rec: Record "Prod. Order Line"; RunTrigger: Boolean)
    var
        Item: Record Item;
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
    begin
        if Rec.IsTemporary then
            exit;

        if Item.Get(Rec."Item No.") then begin
            if Item."I4C Is Length Item" then begin
                RecRef.GetTable(Rec);
                LengthHandler.InsertOrUpdateLengthLine(RecRef);

                Rec."I4C Length" := 0;
                Rec."I4C Num Of Lengths" := 0;
                Rec.Modify(false);
            end;
        end;
    end;


    [EventSubscriber(ObjectType::Table, Database::"Prod. Order Line", 'OnBeforeModifyEvent', '', true, false)]
    local procedure OnBeforeModifyLine(var Rec: Record "Prod. Order Line"; var xRec: Record "Prod. Order Line"; RunTrigger: Boolean)
    var
        Item: Record Item;
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
    begin
        if Rec.IsTemporary or not RunTrigger then
            exit;

        if Item.Get(Rec."Item No.") then begin
            if Item."I4C Is Length Item" then begin
                RecRef.GetTable(Rec);
                LengthHandler.InsertOrUpdateLengthLine(RecRef);

                Rec."I4C Length" := 0;
                Rec."I4C Num Of Lengths" := 0;
            end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"Prod. Order Line", 'OnBeforeDeleteEvent', '', true, false)]
    local procedure OnBeforeDeleteEvent(var Rec: Record "Prod. Order Line"; RunTrigger: Boolean)
    var
        Allocations: Record "I4C Prod Components Allocation";
    begin
        Allocations.SetRange("Prod. Order No.", Rec."Prod. Order No.");
        Allocations.SetRange("Prod. Order Line No.", Rec."Line No.");

        Allocations.DeleteAll();
    end;
}