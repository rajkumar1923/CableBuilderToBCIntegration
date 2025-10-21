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

        isLengthItem := SalesLine.GetItem()."I4C Is Length Item";
        
        if isLengthItem then begin           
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnInsertShptEntryRelationOnAfterItemEntryRelationInsert', '', true, false)]
    local procedure OnInsertShptEntryRelationOnAfterItemEntryRelationInsert_UpdateLengths(SalesShipmentLine: Record "Sales Shipment Line"; var ItemEntryRelation: Record "Item Entry Relation"; xSalesLine: Record "Sales Line")
    var
        Lengths: Record "I4C Lengths";
        QtyToShipBase: Decimal;
    begin
        if (xSalesLine.IsTemporary) or (xSalesLine."Qty. to Ship" = 0) then
            exit;

        isLengthItem := xSalesLine.GetItem()."I4C Is Length Item";
        
        if isLengthItem then begin  
            Lengths.SetRange("Source Type", Database::"Sales Line");         
            Lengths.SetRange("Source SystemId", xSalesLine.SystemId);
            Lengths.SetRange(Post, true);
            Lengths.SetRange("Lot No.", ItemEntryRelation."Lot No.");

            if Lengths.FindSet() then
                begin
                    Lengths."Reservation Entry No":= 0;
                    Lengths."Status Issue":= "I4C Length Status Issue"::Shipped;
                    Lengths.Modify(false);
                end;
        end;

    end;

    var
        isLengthItem: Boolean;
}
