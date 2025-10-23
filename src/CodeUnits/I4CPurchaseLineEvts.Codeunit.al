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
    
    [EventSubscriber(ObjectType::Table, Database::"Purchase Line", 'OnAfterInitQtyToReceive', '', true, false)]
    local procedure OnAfterInitQtyToReceive(var PurchLine: Record "Purchase Line"; CurrFieldNo: Integer)
    var
        Lengths: Record "I4C Lengths";
        QtyToReceiveBase: Decimal;
        NumOfLengths: Integer;
    begin
        if PurchLine.GetItem()."I4C Is Length Item" then begin
            NumOfLengths := PurchLine."I4C Num Of Lengths";
            
            Lengths.SetRange("Source Type", Database::"Purchase Line");
            Lengths.SetRange("Source SystemId", PurchLine.SystemId);
            Lengths.SetRange("Post", true);
            Lengths.SetFilter("Status Receipt", '<>%1', "I4C Length Status Receipt"::Received); 

            if Lengths.FindSet() then
                repeat
                    QtyToReceiveBase += Lengths.GetLengthActualInBaseUnits();
                until Lengths.Next() = 0;
            
            while (0 < NumOfLengths) do begin
                QtyToReceiveBase += PurchLine.CalcBaseQty(PurchLine."I4C Length", 'Length Actual', 'Length Actual(Base)');
                NumOfLengths -= 1;
            end;

            PurchLine."Qty. to Receive (Base)" := QtyToReceiveBase;
        end;
    end;
}