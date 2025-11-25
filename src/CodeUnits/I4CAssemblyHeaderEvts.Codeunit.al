codeunit 50125 "I4C Assembly Header Evts"
{
    [EventSubscriber(ObjectType::Table, Database::"Assembly Header", 'OnAfterInsertEvent', '', true, false)]
    local procedure OnAfterInsertLine(var Rec: Record "Assembly Header"; RunTrigger: Boolean)
    var
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
        Item: Record Item;
    begin
        if Rec.IsTemporary or not RunTrigger then
            exit;

        if Item.Get(Rec."Item No.") then begin
            if Item."I4C Is Length Item" then begin
                RecRef.GetTable(Rec);
                LengthHandler.InsertOrUpdateLengthLine(RecRef);

                if (Rec."I4C Num Of Lengths" <> 0) and (Rec."I4C Length" <> 0) then begin
                    Rec."I4C Length" := 0;
                    Rec."I4C Num Of Lengths" := 0;
                    Rec.Modify(false);
                end;
            end;
        end;
    end;


    [EventSubscriber(ObjectType::Table, Database::"Assembly Header", 'OnBeforeModifyEvent', '', true, false)]
    local procedure OnBeforeModifyLine(var Rec: Record "Assembly Header"; var xRec: Record "Assembly Header"; RunTrigger: Boolean)
    var
        RecRef: RecordRef;
        LengthHandler: Codeunit "I4C Length Creator";
        Item: Record Item;
    begin
        if Rec.IsTemporary or not RunTrigger then
            exit;

        if Item.Get(Rec."Item No.") then begin
            if Item."I4C Is Length Item" then begin
                RecRef.GetTable(Rec);
                LengthHandler.InsertOrUpdateLengthLine(RecRef);

                if (Rec."I4C Num Of Lengths" <> 0) and (Rec."I4C Length" <> 0) then begin
                    Rec."I4C Length" := 0;
                    Rec."I4C Num Of Lengths" := 0;
                end;
            end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"Assembly Header", 'OnAfterSetReservationFilters', '', true, false)]
    local procedure OnAfterSetReservationFilters(var ReservEntry: Record "Reservation Entry"; AssemblyHeader: Record "Assembly Header");
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
        TableContext: Record "I4C Table Context";
    begin

        Item.Get(AssemblyHeader."Item No.");

        if Item."I4C Is Length Item" and TableContext.Exist(AssemblyHeader) then begin
            FilterText := '';
            First := true;
            Lengths.SetRange("Source Type", Database::"Assembly Header");
            Lengths.SetRange("Source SystemId", AssemblyHeader.SystemId);
            Lengths.SetRange(Post, true);

            if Lengths.FindSet(false) then
                repeat
                    if not First then
                        FilterText += '|';
                    FilterText += Format(Lengths."Lot No.");
                    First := false;
                until Lengths.Next() = 0;

            // 🔹 Step 4: Apply the filter to the ReservationEntry record
            if FilterText <> '' then
                ReservEntry.SetFilter("Lot No.", FilterText)
            else
                // No selected lengths => no reservation validation should occur
                ReservEntry.SetRange("Entry No.", 0);
        end
    end;

    [EventSubscriber(ObjectType::Table, Database::"Assembly Header", 'OnAfterInitQtyToAssemble', '', true, false)]
    local procedure OnAfterInitQtyToAssemble(var AssemblyHeader: Record "Assembly Header"; CallingFieldNo: Integer)
    var
        Lengths: Record "I4C Lengths";
    begin
        Lengths.Reset();
        Lengths.SetRange("Source Type", Database::"Assembly Header");
        Lengths.SetRange("Source SystemId", AssemblyHeader.SystemId);
        if Lengths.FindSet() then begin
            repeat
                Lengths.Validate(Post, true);

                Lengths.Modify(false);
            until Lengths.Next() = 0;
        end;
    end;
}