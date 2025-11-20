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
            Database::"Transfer Line":
                HandleTransferLineOutBound(RecRef);
            Database::"Assembly Header":
                HandleAssemblyHeader(RecRef);
            else
                Error('Handler not implemented for source type: %1', SourceType);
        end;
    end;

    /// <summary>
    /// Handles insertion of Lengths record for a Sales Line.
    /// </summary>
    local procedure HandleSalesLine(RecRef: RecordRef)
    var
        SalesLine: Record "Sales Line";
        StatusIssue: Enum "I4C Length Status Issue";
    begin
        RecRef.SetTable(SalesLine);

        if SalesLine."Document Type" = SalesLine."Document Type"::Quote then
            StatusIssue := "I4C Length Status Issue"::QuotationIssue
        else
            StatusIssue := "I4C Length Status Issue"::Open;

        if ((0 < SalesLine."I4C Num Of Lengths")
        and (0 <> SalesLine."I4C Length")) then begin
            InsertLength(
                        SalesLine.SystemId,
                        Database::"Sales Line",
                        SalesLine."Document Type".AsInteger(),
                        SalesLine."Document No.",
                        SalesLine."Line No.",
                        SalesLine."No.",
                        SalesLine."I4C Num Of Lengths",
                        SalesLine."I4C Length",
                        false,
                        '',
                        0,
                        StatusIssue,
                        "I4C Length Status Receipt"::Open);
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

    local procedure HandleAssemblyHeader(RecRef: RecordRef)
    var
        AssemblyHeader: Record "Assembly Header";
    begin
        RecRef.SetTable(AssemblyHeader);

        if ((0 < AssemblyHeader."I4C Num Of Lengths")
        and (0 <> AssemblyHeader."I4C Length")) then begin
            InsertLength(
                        AssemblyHeader.SystemId,
                        Database::"Assembly Header",
                        AssemblyHeader."Document Type".AsInteger(),
                        AssemblyHeader."No.",
                        0,
                        AssemblyHeader."Item No.",
                        AssemblyHeader."I4C Num Of Lengths",
                        AssemblyHeader."I4C Length",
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
    /// Handles insertion of Lengths record for a Transfer Line.
    /// </summary>
    local procedure HandleTransferLineOutBound(RecRef: RecordRef)
    var
        TransferLine: Record "Transfer Line";
    begin
        RecRef.SetTable(TransferLine);

        if ((0 < TransferLine."I4C Num Of Lengths")
        and (0 <> TransferLine."I4C Length")) then begin
            InsertLength(
                        TransferLine.SystemId,
                        Database::"Transfer Line",
                        "Transfer Direction"::Outbound.AsInteger(),
                        TransferLine."Document No.",
                        TransferLine."Line No.",
                        TransferLine."Item No.",
                        TransferLine."I4C Num Of Lengths",
                        TransferLine."I4C Length",
                        false,
                        '',
                        0);
        end;
    end;

    /// <summary>
    /// Core logic to insert or update a Lengths record.
    /// </summary>
    local procedure InsertLength(
        SystemId: Guid;
        SourceType: Integer;
        SourceSubType: Option;
        DocumentNo: Code[20];
        SourceRefNo: Integer;
        ItemNo: Code[20];
        NumOfLength: Integer;
        Length: Decimal;
        ShouldAssignLotNo: Boolean;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer)
    var
        Lengths: Record "I4C Lengths";
        LotIdGenerator: Codeunit "I4C Lot No Creator For Lengths";
        Item: Record Item;
        NoSeries: Codeunit "No. Series";
        SalesDocType: Enum "Sales Document Type";
    begin
        // if Lengths.Get(SourceType, SystemId) then
        //     Lengths.Delete();

        while (NumOfLength > 0) do begin

            Lengths.Init();

            Lengths."Entry No." := 0;
            Lengths."Source Type" := SourceType;
            Lengths."Source SystemId" := SystemId;
            Lengths."Source Subtype" := SourceSubType;
            Lengths."Source ID" := DocumentNo;
            Lengths."Source Ref. No." := SourceRefNo;
            Lengths."Length In order Unit" := Length;
            Lengths.Validate("Length Actual", Length);
            Lengths."Item No." := ItemNo;
            Lengths."Tolerance Type" := "I4C Tolerance Type"::Exact;
            Lengths."Under Delivery" := 0;
            Lengths."Over Delivery" := 0;
            Lengths."Status Issue" := Lengths."Status Issue"::Open;
            Lengths."Source Prod. Order Line" := SourceProdOrderLine;
            Lengths."Source Batch Name" := SourceBatchName;
            Lengths."Post" := true;

            if (ShouldAssignLotNo) then begin
                Item.Get(ItemNo);

                Lengths."Lot No." := NoSeries.GetNextNo(Item."Lot Nos.");
                LotIdGenerator.CreateTrackingLinesForLength(Lengths);
            end;

            // case SourceType of
            //     Database::"Sales Line":
            //         begin
            //             if SourceType = SalesDocType::Quote.AsInteger() then
            //                 Lengths."Status Issue" := "I4C Length Status Issue"::QuotationIssue
            //             else
            //                 Lengths."Status Issue" := "I4C Length Status Issue"::Open;
            //         end;
            //     else
            //         // Existing logic for Prod. Order, Purchase, etc.
            //         Lengths."Status Issue" := "I4C Length Status Issue"::Open;
            // end;


            Lengths.Insert(true);

            NumOfLength := NumOfLength - 1;
        end;

    end;

    local procedure InsertLength(
        SystemId: Guid;
        SourceType: Integer;
        SourceSubType: Option;
        DocumentNo: Code[20];
        SourceRefNo: Integer;
        ItemNo: Code[20];
        NumOfLength: Integer;
        Length: Decimal;
        ShouldAssignLotNo: Boolean;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer;
        LengthStatusIssue: Enum "I4C Length Status Issue";
        LengthStatusReceipt: Enum "I4C Length Status Receipt")
    var
        Lengths: Record "I4C Lengths";
        LotIdGenerator: Codeunit "I4C Lot No Creator For Lengths";
        Item: Record Item;
        NoSeries: Codeunit "No. Series";
    begin
        // if Lengths.Get(SourceType, SystemId) then
        //     Lengths.Delete();

        while (NumOfLength > 0) do begin

            Lengths.Init();

            Lengths."Entry No." := 0;
            Lengths."Source Type" := SourceType;
            Lengths."Source SystemId" := SystemId;
            Lengths."Source Subtype" := SourceSubType;
            Lengths."Source ID" := DocumentNo;
            Lengths."Source Ref. No." := SourceRefNo;
            Lengths."Length In order Unit" := Length;
            Lengths.Validate("Length Actual", Length);
            Lengths."Item No." := ItemNo;
            Lengths."Tolerance Type" := "I4C Tolerance Type"::Exact;
            Lengths."Under Delivery" := 0;
            Lengths."Over Delivery" := 0;
            Lengths."Status Issue" := Lengths."Status Issue"::Open;
            Lengths."Source Prod. Order Line" := SourceProdOrderLine;
            Lengths."Source Batch Name" := SourceBatchName;
            lengths."Status Issue" := LengthStatusIssue;
            lengths."Status Receipt" := LengthStatusReceipt;
            Lengths."Post" := true;

            if (ShouldAssignLotNo) then begin
                Item.Get(ItemNo);

                Lengths."Lot No." := NoSeries.GetNextNo(Item."Lot Nos.");
                LotIdGenerator.CreateTrackingLinesForLength(Lengths);
            end;


            Lengths.Insert(true);

            NumOfLength := NumOfLength - 1;
        end;

    end;
}
