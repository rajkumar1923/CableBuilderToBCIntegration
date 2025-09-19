codeunit 50111 "I4C Length Creator"
{
    Subtype = Normal;

    /// <summary>
    /// Entry point to insert or update Length line based on RecordRef.
    /// </summary>
    procedure InsertOrUpdateLengthLine(RecRef: RecordRef)
    begin
        InsertForSource(RecRef.Number(), RecRef);
    end;

    /// <summary>
    /// Dispatches the insert logic to the appropriate method based on source type.
    /// </summary>
    local procedure InsertForSource(SourceType: Integer; RecRef: RecordRef)
    begin
        case SourceType of
            Database::"Sales Line":
                HandleSalesLine(RecRef);
            Database::"Purchase Line":
                HandlePurchaseLine(RecRef);
            Database::"Prod. Order Line":
                HandleProdOrderLine(RecRef);
            else
                Error('Handler not implemented for source type: %1', SourceType);
        end;
    end;

    /// <summary>
    /// Handles insertion of Lengths record for a Sales Line.
    /// </summary>
    local procedure HandleSalesLine(RecRef: RecordRef)
    var
        salesLine: Record "Sales Line";
    begin
        RecRef.SetTable(salesLine);

        if ((0 < salesLine."I4C Num Of Lengths")
        and (0 <> salesLine."I4C Length")) then begin
            InsertLength(
                        salesLine.SystemId,
                        Database::"Sales Line",
                        salesLine."Document Type".AsInteger(),
                        salesLine."Document No.",
                        salesLine."Line No.",
                        salesLine."No.",
                        salesLine."I4C Num Of Lengths",
                        salesLine."I4C Length",
                        false,
                        '',
                        0);
        end;
    end;

    /// <summary>
    /// Handles insertion of Lengths record for a Purchase Line.
    /// </summary>
    local procedure HandlePurchaseLine(RecRef: RecordRef)
    var
        PurchaseLine: Record "Purchase Line";
    begin
        RecRef.SetTable(PurchaseLine);

        if ((0 < PurchaseLine."I4C Num Of Lengths")
        and (0 <> PurchaseLine."I4C Length")) then begin
            InsertLength(
                        PurchaseLine.SystemId,
                        Database::"Purchase Line",
                        PurchaseLine."Document Type".AsInteger(),
                        PurchaseLine."Document No.",
                        PurchaseLine."Line No.",
                        PurchaseLine."No.",
                        PurchaseLine."I4C Num Of Lengths",
                        PurchaseLine."I4C Length",
                        true,
                        '',
                        0);
        end;
    end;

    /// <summary>
    /// Handles insertion of Lengths record for a Prod. order Line.
    /// </summary>
    local procedure HandleProdOrderLine(RecRef: RecordRef)
    var
        ProdOrderLine: Record "Prod. Order Line";
    begin
        RecRef.SetTable(ProdOrderLine);

        if ((0 < ProdOrderLine."I4C Num Of Lengths")
        and (0 <> ProdOrderLine."I4C Length")) then begin
            InsertLength(
                        ProdOrderLine.SystemId,
                        Database::"Prod. Order Line",
                        ProdOrderLine.Status.AsInteger(),
                        ProdOrderLine."Prod. Order No.",
                        0,
                        ProdOrderLine."Item No.",
                        ProdOrderLine."I4C Num Of Lengths",
                        ProdOrderLine."I4C Length",
                        true,
                        '',
                        ProdOrderLine."Line No.");
        end;
    end;

    /// <summary>
    /// Core logic to insert or update a Lengths record.
    /// </summary>
    local procedure InsertLength(
        systemId: Guid;
        sourceType: Integer;
        sourceSubTye: Option;
        documentNo: Code[20];
        sourceRefNo: Integer;
        itemNo: Code[20];
        numOfLength: Integer;
        length: Decimal;
        ShouldAssignLotNo: Boolean;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer)
    var
        lengths: Record "I4C Lengths";
        lotIdGenerator: Codeunit "I4C Lot No Creator For Lengths";
        Item: Record Item;
        NoSeries: Codeunit "No. Series";
    begin
        // if Lengths.Get(SourceType, SystemId) then
        //     Lengths.Delete();

        while (NumOfLength > 0) do begin

            lengths.Init();

            lengths."Entry No." := 0;
            lengths."Source Type" := sourceType;
            lengths."Source SystemId" := systemId;
            lengths."Source Subtype" := sourceSubTye;
            lengths."Source ID" := documentNo;
            lengths."Source Ref. No." := sourceRefNo;
            lengths."Length In order Unit" := length;
            lengths.Validate("Length Actual", length);
            lengths."Item No." := itemNo;
            lengths."Tolerance Type" := "I4C Tolerance Type"::Exact;
            lengths."Under Delivery" := 0;
            lengths."Over Delivery" := 0;
            lengths."Status Issue" := lengths."Status Issue"::Open;
            lengths."Source Prod. Order Line" := SourceProdOrderLine;
            lengths."Source Batch Name" := SourceBatchName;

            if (ShouldAssignLotNo) then begin
                Item.Get(itemNo);

                lengths."Lot No." := NoSeries.GetNextNo(Item."Lot Nos.");
                lengths."Reservation Entry No" := lotIdGenerator.CreateTrackingLinesForLength(lengths);
            end;


            lengths.Insert(true);

            numOfLength := numOfLength - 1;
        end;

    end;
}
