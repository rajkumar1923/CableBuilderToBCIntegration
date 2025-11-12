codeunit 50145 "I4C Purch Post Evts"
{
    Subtype = Normal;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforeModifyTempLine', '', true, false)]
    local procedure OnBeforeModifyTempLine(var TempPurchaseLine: Record "Purchase Line" temporary)
    var
        Lengths: Record "I4C Lengths";
        QtyToReceiveBase: Decimal;
    begin
        if TempPurchaseLine."Qty. to Receive" = 0 then
            exit;

        IsLengthItem := TempPurchaseLine.GetItem()."I4C Is Length Item";

        if IsLengthItem then begin
            Lengths.FindByTypeAndSystemId(Database::"Purchase Line", TempPurchaseLine.SystemId, false);
            Lengths.SetRange(Post, false);

            if Lengths.FindSet() then
                repeat
                begin
                    Lengths.Post := true;
                    QtyToReceiveBase += Lengths.GetLengthActualInBaseUnits();
                    Lengths.Modify(false);
                end;
                until Lengths.Next() = 0;

            TempPurchaseLine."Qty. to Receive (Base)" := QtyToReceiveBase;
        end;
    end;

    var
        IsLengthItem: Boolean;
}
