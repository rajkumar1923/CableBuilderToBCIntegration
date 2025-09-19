codeunit 50120 "I4C Sales Line Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Sales Line", 'OnAfterInsertEvent', '', true, false)]
    local procedure OnAfterInsertLine(var Rec: Record "Sales Line"; RunTrigger: Boolean)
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


    [EventSubscriber(ObjectType::Table, Database::"Sales Line", 'OnBeforeModifyEvent', '', true, false)]
    local procedure OnBeforeModifyLine(var Rec: Record "Sales Line"; var xRec: Record "Sales Line"; RunTrigger: Boolean)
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