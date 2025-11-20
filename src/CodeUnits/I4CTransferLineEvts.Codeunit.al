codeunit 50126 "I4C Transfer Line Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Transfer Line", 'OnAfterInsertEvent', '', true, false)]
    local procedure OnAfterInsertLine(var Rec: Record "Transfer Line"; RunTrigger: Boolean)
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


    [EventSubscriber(ObjectType::Table, Database::"Transfer Line", 'OnBeforeModifyEvent', '', true, false)]
    local procedure OnBeforeModifyLine(var Rec: Record "Transfer Line"; var xRec: Record "Transfer Line"; RunTrigger: Boolean)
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

        if Rec.Quantity <> xRec.Quantity then
            Rec.UpdateWithWarehouseShipReceive();
    end;

    [EventSubscriber(ObjectType::table, database::"Transfer Line", 'OnAfterUpdateWithWarehouseShipReceive', '', true, false)]
    local procedure OnAfterUpdateWithWarehouseShipReceive(var TransferLine: Record "Transfer Line"; CurrentFieldNo: Integer)
    var
        Lengths: Record "I4C Lengths";
        QtyToShipBase: Decimal;
        QtyToShip: Decimal;
        qtyToReceiveBase: Decimal;
        qtyToReceive: Decimal;
        IslengthItem: Boolean;
        Item: Record Item;
    begin
        if Item.get(TransferLine."Item No.") and not Item."I4c Is Length Item" then
            exit;

        if (TransferLine.IsTemporary) then
            exit;

        Lengths.FindByTypeAndSystemId(Database::"Transfer Line", TransferLine.SystemId, false);

        if Lengths.FindSet() then begin
            repeat
            begin
                Lengths.Post := true;
                if (Lengths."Status Issue".AsInteger() < Lengths."Status Issue"::Shipped.AsInteger()) then begin
                    QtyToShipBase += Lengths.GetLengthActualInBaseUnits();
                    QtyToShip += Lengths."Length Actual";
                end
                else if (Lengths."Status Issue" = Lengths."Status Issue"::Shipped) then begin
                    qtyToReceiveBase += Lengths.GetLengthActualInBaseUnits();
                    qtyToReceive += Lengths."Length Actual";
                end;
                Lengths.Modify(false);
            end;
            until Lengths.Next() = 0;

            TransferLine."Qty. to Ship (Base)" := QtyToShipBase;
            TransferLine."Qty. to Ship" := QtyToShip;
            TransferLine."Qty. to Receive (Base)" := qtyToReceiveBase;
            TransferLine."Qty. to Receive" := qtyToReceive;
        end;
    end;

}