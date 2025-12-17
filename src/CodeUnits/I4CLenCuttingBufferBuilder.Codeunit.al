codeunit 50116 "I4C Len Cutting Buffer Builder"
{
    Subtype = Normal;

    procedure BuildForContext(SessionId: Guid; SourceType: Integer; SourceSystemId: Guid)
    var
        LengthRec: Record "I4C Lengths";
        Parent: Record "I4C Len Cutting Input Len";
        Child: Record "I4C Len Cutting Output Len";
        ParentKey: Text[200];
        ParentMap: Dictionary of [Text, Integer]; // count per (Item|Lot|Loc)
        CuttingProcessor: Codeunit "I4C Length Cutting Processor";
    begin
        ClearSession(SessionId);

        // 1) Loop lengths in context and create child rows
        LengthRec.Reset();
        LengthRec.SetRange("Source Type", SourceType);
        LengthRec.SetRange("Source SystemId", SourceSystemId);
        LengthRec.SetRange("Is Cutting Required", true);

        if LengthRec.FindSet() then
            repeat
                // Child row
                Child.Init();
                Child."Entry No." := 0;
                Child."Session Id" := SessionId;
                Child."Item No." := LengthRec."Item No.";
                Child."Input Lot No." := LengthRec."Lot No.";
                Child."Length Entry No." := LengthRec."Entry No.";
                Child."Cut Length" := LengthRec."Length Actual";
                Child."Location Code" := LengthRec.GetLocationCode();
                Child."Output Lot No." := CuttingProcessor.GetNewLotForLength(LengthRec."Item No.", LengthRec."Lot No."); // or suggest via your GetNewLotForLength(Len)
                Child."Under Delivery" := LengthRec.GetUnderDeliveryValue();
                Child."Over Delivery" := LengthRec.GetOverDeliveryValue();
                Child.Selected := true;

                Child.Insert();

                // Accumulate parent counts
                ParentKey := StrSubstNo('%1|%2|%3', LengthRec."Item No.", LengthRec."Lot No.", LengthRec.GetLocationCode());
                if not ParentMap.ContainsKey(ParentKey) then
                    ParentMap.Add(ParentKey, 1)
                else
                    ParentMap.Set(ParentKey, ParentMap.Get(ParentKey) + 1);
            until LengthRec.Next() = 0;

        // 2) Build parent rows from the map
        foreach ParentKey in ParentMap.Keys do begin
            Parent.Init();

            Parent."Entry No." := 0;
            Parent."Session Id" := SessionId;
            Parent."Item No." := CopyStr(SelectStr(1, ParentKey, '|'), 1, 20);
            Parent."Lot No." := CopyStr(SelectStr(2, ParentKey, '|'), 1, 50);
            Parent."Location Code" := CopyStr(SelectStr(3, ParentKey, '|'), 1, 10);
            Parent."No. of Cuts" := ParentMap.Get(ParentKey);
            Parent.Selected := true;

            Parent.Insert();
        end;
    end;

    procedure BuildForContextForSelectedLengths(SessionId: Guid; SourceType: Integer; SourceSystemId: Guid; var Lengths: Record "I4C Lengths")
    var
        Parent: Record "I4C Len Cutting Input Len";
        Child: Record "I4C Len Cutting Output Len";
        ParentKey: Text[200];
        ParentMap: Dictionary of [Text, Integer]; // count per (Item|Lot|Loc)
        CuttingProcessor: Codeunit "I4C Length Cutting Processor";
    begin
        ClearSession(SessionId);

        repeat
            // Child row
            Child.Init();
            Child."Entry No." := 0;
            Child."Session Id" := SessionId;
            Child."Item No." := Lengths."Item No.";
            Child."Input Lot No." := Lengths."Lot No.";
            Child."Length Entry No." := Lengths."Entry No.";
            Child."Cut Length" := Lengths."Length Actual";
            Child."Location Code" := Lengths.GetLocationCode();
            Child."Output Lot No." := CuttingProcessor.GetNewLotForLength(Lengths."Item No.", Lengths."Lot No."); // or suggest via your GetNewLotForLength(Len)
            Child."Under Delivery" := Lengths.GetUnderDeliveryValue();
            Child."Over Delivery" := Lengths.GetOverDeliveryValue();
            Child.Selected := true;

            Child.Insert();

            // Accumulate parent counts
            ParentKey := StrSubstNo('%1|%2|%3', Lengths."Item No.", Lengths."Lot No.", Lengths.GetLocationCode());
            if not ParentMap.ContainsKey(ParentKey) then
                ParentMap.Add(ParentKey, 1)
            else
                ParentMap.Set(ParentKey, ParentMap.Get(ParentKey) + 1);
        until Lengths.Next() = 0;

        // 2) Build parent rows from the map
        foreach ParentKey in ParentMap.Keys do begin
            Parent.Init();

            Parent."Entry No." := 0;
            Parent."Session Id" := SessionId;
            Parent."Item No." := CopyStr(SelectStr(1, ParentKey, '|'), 1, 20);
            Parent."Lot No." := CopyStr(SelectStr(2, ParentKey, '|'), 1, 50);
            Parent."Location Code" := CopyStr(SelectStr(3, ParentKey, '|'), 1, 10);
            Parent."No. of Cuts" := ParentMap.Get(ParentKey);
            Parent.Selected := true;

            Parent.Insert();
        end;
    end;

    procedure BuildForContextForRelatedCutting(SessionId: Guid; var Lengths: Record "I4C Lengths"; var SupplyRec: Record "I4C Supply")
    var
        Child: Record "I4C Related Item Output";
        CuttingProcessor: Codeunit "I4C Length Cutting Processor";
        AvailableQty: Decimal;
    begin
        ClearSession(SessionId);
        AvailableQty := SupplyRec."Available Quantity";

        repeat
            // Child row
            if AvailableQty - Lengths."Length Actual" < 0 then
                break;

            AvailableQty -= Lengths."Length Actual";

            Child.Init();
            Child."Entry No." := 0;
            Child."Session Id" := SessionId;
            Child."Item No." := Lengths."Item No.";
            Child."Input Lot No." := SupplyRec."Lot No.";
            Child."Length Entry No." := Lengths."Entry No.";
            Child."Cut Length" := Lengths."Length Actual";
            Child."Location Code" := Lengths.GetLocationCode();
            Child."Output Lot No." := CuttingProcessor.GetNewLotForLength(Lengths."Item No.", SupplyRec."Lot No."); // or suggest via your GetNewLotForLength(Len)
            Child."Under Delivery" := Lengths.GetUnderDeliveryValue();
            Child."Over Delivery" := Lengths.GetOverDeliveryValue();


            Child.Insert(true);

        until Lengths.Next() = 0;
    end;

    procedure BuildForContextForNonLengthRelatedCutting(SessionId: Guid; RecRef: RecordRef; var SupplyRec: Record "I4C Supply")
    var
        Child: Record "I4C Related Item Output";
        CuttingProcessor: Codeunit "I4C Length Cutting Processor";
        AvailableQty: Decimal;
    begin

        case RecRef.Number() of
            Database::"Sales Line":
                BuildForContextUsingSales(SessionId, RecRef, SupplyRec);

        end;
    end;

    local procedure BuildForContextUsingSales(SessionId: Guid; RecRef: RecordRef; var SupplyRec: Record "I4C Supply")
    var
        Child: Record "I4C Related Item Output";
        SalesLine: Record "Sales Line";
        NoSeries: Codeunit "No. Series";
    begin
        // Child row
        RecRef.SetTable(SalesLine);

        ClearSession(SessionId);

        Child.Init();
        Child."Entry No." := 0;
        Child."Session Id" := SessionId;
        Child."Item No." := SalesLine."No.";
        Child."Input Lot No." := SupplyRec."Lot No.";
        Child."Cut Length" := SalesLine."Quantity (Base)" - SalesLine."Reserved Qty. (Base)";
        Child."Location Code" := SalesLine."Location Code";

        Child."Source Type" := Database::"Sales Line";
        Child."Source ID" := SalesLine."Document No.";
        Child."Source Ref. No." := SalesLine."Line No.";
        Child."Source SystemId" := SalesLine.SystemId;

        // if SalesLine.GetItem()."Item Tracking Code" <> '' then begin
        //     Child."Output Lot No." := NoSeries.GetNextNo(SalesLine.GetItem()."Lot Nos.");
        // end;

        Child.Insert(true);
    end;

    procedure ClearSession(SessionId: Guid)
    var
        Parent: Record "I4C Len Cutting Input Len";
        Child: Record "I4C Len Cutting Output Len";
        RelatedChild: Record "I4C Related Item Output";
    begin
        Parent.Reset();
        Parent.SetRange("Session Id", SessionId);

        if not Parent.IsEmpty() then
            Parent.DeleteAll();

        Child.Reset();
        Child.SetRange("Session Id", SessionId);

        if not Child.IsEmpty() then
            Child.DeleteAll();

        RelatedChild.Reset();
        RelatedChild.SetRange("Session Id", SessionId);

        if not RelatedChild.IsEmpty() then
            RelatedChild.DeleteAll();
    end;

    // Small helper to split our composite key
    local procedure SelectStr(Index: Integer; Source: Text; Sep: Text[1]): Text
    var
        P: Integer;
        S: Text;
    begin
        // naive splitter for 3-part key "A|B|C"
        case Index of
            1:
                begin
                    P := StrPos(Source, Sep);
                    exit(CopyStr(Source, 1, P - 1));
                end;
            2:
                begin
                    P := StrPos(Source, Sep);
                    S := CopyStr(Source, P + 1);
                    P := StrPos(S, Sep);
                    exit(CopyStr(S, 1, P - 1));
                end;
            3:
                begin
                    P := StrPos(Source, Sep);
                    S := CopyStr(Source, P + 1);
                    P := StrPos(S, Sep);
                    exit(CopyStr(S, P + 1));
                end;
        end;
    end;
}
