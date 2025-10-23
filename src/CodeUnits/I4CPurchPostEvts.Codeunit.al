codeunit 50143 "I4C Purch Post Evts"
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforeInsertRcptEntryRelation', '', true, false)]
    local procedure OnBeforeInsertRcptEntryRelation_UpdateLengths(PurchaseLine: Record "Purchase Line"; var PurchRcptLine: Record "Purch. Rcpt. Line"; var TempHandlingSpecification: Record "Tracking Specification" temporary; TempTrackingSpecificationInv: Record "Tracking Specification" temporary; ItemLedgShptEntryNo: Integer; var Result: Integer; var IsHandled: Boolean)
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
    begin
        if IsHandled then
            exit;

        if (not TempHandlingSpecification.FindFirst()) or (PurchaseLine.IsTemporary) or (PurchaseLine."Qty. to Receive" = 0) then
            exit;

        IsLengthItem := PurchaseLine.GetItem()."I4C Is Length Item";
        
        if IsLengthItem then begin  
            FilterText := '';
            First:= true;
            Lengths.SetRange("Source Type", Database::"Purchase Line");         
            Lengths.SetRange("Source SystemId", PurchaseLine.SystemId);
            Lengths.SetRange("Post", true);

            if TempHandlingSpecification.FindSet() then begin
                repeat
                    if TempHandlingSpecification."Lot No." <> '' then begin
                        if not First then
                            FilterText += '|';
                        FilterText += Format(TempHandlingSpecification."Lot No.");
                        First := false;
                    end;
                until TempHandlingSpecification.Next() = 0;
            end;

            if FilterText <> '' then
                Lengths.SetFilter("Lot No.", FilterText)
            else
                Lengths.SetRange("Lot No.", '');
                        
            if Lengths.FindSet() then begin
                repeat
                    Lengths."Status Receipt" := "I4C Length Status Receipt"::Received;
                    Lengths.Modify(false);
                until Lengths.Next() = 0;
            end;
        end;

    end;

    var
        IsLengthItem: Boolean;
}
