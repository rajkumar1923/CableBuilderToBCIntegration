codeunit 50119 "I4C Purchase Line Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Purchase Line", 'OnAfterInsertEvent', '', true, false)]
    local procedure OnAfterInsertLine(var Rec: Record "Purchase Line"; RunTrigger: Boolean)
    var
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
    begin
        if Rec.IsTemporary then
            exit;

        if Rec.GetItem()."I4C Is Length Item" then begin
            RecRef.GetTable(Rec);
            LengthHandler.InsertOrUpdateLengthLine(RecRef);

            Rec."I4C Length" := 0;
            Rec."I4C Num Of Lengths" := 0;
            Rec.Modify(false);
        end;
    end;


    [EventSubscriber(ObjectType::Table, Database::"Purchase Line", 'OnBeforeModifyEvent', '', true, false)]
    local procedure OnBeforeModifyLine(var Rec: Record "Purchase Line"; var xRec: Record "Purchase Line"; RunTrigger: Boolean)
    var
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
    begin
        if Rec.IsTemporary or not RunTrigger then
            exit;

        if Rec.GetItem()."I4C Is Length Item" then begin
            RecRef.GetTable(Rec);
            LengthHandler.InsertOrUpdateLengthLine(RecRef);

            Rec."I4C Length" := 0;
            Rec."I4C Num Of Lengths" := 0;
        end;
    end;
}