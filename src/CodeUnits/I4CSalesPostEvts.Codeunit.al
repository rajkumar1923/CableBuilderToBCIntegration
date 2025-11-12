codeunit 50140 "I4C Sales Post Evts"
{
    Subtype = Normal;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnModifyTempLineOnBeforeSalesLineModify', '', true, false)]
    local procedure OnModifyTempLineOnBeforeSalesLineModify(var SalesLine: Record "Sales Line")
    var
        Lengths: Record "I4C Lengths";
        QtyToShipBase: Decimal;
    begin
        if (SalesLine.IsTemporary) or (SalesLine."Qty. to Ship" = 0) then
            exit;

        IsLengthItem := SalesLine.GetItem()."I4C Is Length Item";

        if IsLengthItem then begin
            Lengths.FindByTypeAndSystemId(Database::"Sales Line", SalesLine.SystemId, false);
            Lengths.SetRange(Post, false);

            if Lengths.FindSet() then
                repeat
                begin
                    Lengths.Post := true;
                    QtyToShipBase += Lengths.GetLengthActualInBaseUnits();
                    Lengths.Modify(false);
                end;
                until Lengths.Next() = 0;

            SalesLine."Qty. to Ship (Base)" := QtyToShipBase;
        end;
    end;

    var
        IsLengthItem: Boolean;
}
