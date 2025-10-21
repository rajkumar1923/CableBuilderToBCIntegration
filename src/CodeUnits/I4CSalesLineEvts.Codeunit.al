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

    [EventSubscriber(ObjectType::Table, Database::"Sales Line", 'OnInitQtyToShipOnBeforeCheckServItemCreation', '', true, false)]
    local procedure OnInitQtyToShipOnBeforeCheckServItemCreation(var SalesLine: Record "Sales Line")
    var
        Lengths: Record "I4C Lengths";
        QtyToShipBase: Decimal;
        NumOfLengths: Integer;
    begin
        if SalesLine.GetItem()."I4C Is Length Item" then begin
            NumOfLengths := SalesLine."I4C Num Of Lengths";
            
            Lengths.SetRange("Source Type", Database::"Sales Line");
            Lengths.SetRange("Source SystemId", SalesLine.SystemId);
            Lengths.SetRange("Post", true);
            Lengths.SetFilter("Status Issue", '<>%1', "I4C Length Status Issue"::Shipped);

            if Lengths.FindSet() then
                repeat
                    QtyToShipBase += Lengths.GetLengthActualInBaseUnits();
                until Lengths.Next() = 0;
            
            while (0 < NumOfLengths) do begin
                QtyToShipBase += SalesLine.CalcBaseQty(SalesLine."I4C Length", 'Length Actual', 'Length Actual(Base)');
                NumOfLengths -= 1;
            end;

            SalesLine."Qty. to Ship (Base)" := QtyToShipBase;
        end;
    end;
}