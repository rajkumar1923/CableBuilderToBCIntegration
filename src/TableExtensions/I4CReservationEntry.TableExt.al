tableextension 50143 "I4C Reservation Entry Ext" extends "Reservation Entry"
{
    procedure I4CFilterReservationEntriesForLenItems()
    var
        Lengths: Record "I4C Lengths";
        FilterText: Text;
        First: Boolean;
        Item: Record Item;
    begin
        Item.Get(Rec."Item No.");
        IsLengthItem := Item."I4C Is Length Item";

        if IsLengthItem then begin
            FilterText := '';
            First := true;
            Lengths.SetSourceFilter(Rec."Source Type", Rec."Source Subtype", Rec."Source ID", Rec."Source Ref. No.", false);
            Lengths.SetRange(Post, true);

            if Lengths.FindSet() then
                repeat
                    if Lengths."Lot No." <> '' then begin
                        if not First then
                            FilterText += '|';
                        FilterText += Format(Lengths."Lot No.");
                        First := false;
                    end;
                until Lengths.Next() = 0;

            if FilterText <> '' then
                Rec.SetFilter("Lot No.", FilterText)
            else
                Rec.SetRange("Lot No.", '');
        end
    end;

    procedure I4CGetSourceTypeCaption(): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Rec."Source Type");
        exit(RecRef.Caption);
    end;

    procedure I4CFilterSurplusEntries(
        SourceType: Integer;
        SourceSubtype: Integer;
        SourceID: Code[20];
        SourceRefNo: Integer;
        SourceKey: Boolean;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer;
        LotNo: Code[50])
    begin
        Rec.Reset();
        Rec.SetSourceFilter(
            SourceType,
            SourceSubtype,
            SourceID,
            SourceRefNo,
            false);

        Rec.SetSourceFilter(
            SourceBatchName,
            SourceProdOrderLine);

        if LotNo <> '' then
            Rec.SetRange("Lot No.", LotNo);

        Rec.SetRange(Rec."Reservation Status", Rec."Reservation Status"::Surplus);
        Rec.SetRange(Positive, true);
    end;

    var
        IsLengthItem: Boolean;
}