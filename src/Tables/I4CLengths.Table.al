table 50111 "I4C Lengths"
{
    DataClassification = CustomerContent;
    DataCaptionFields = "Source Id", "Item No.";
    Caption = 'Lengths';

    fields
    {
        field(14; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }

        field(1; "Source Type"; Integer)
        {
            Caption = 'Source Type';
        }
        field(2; "Source Subtype"; Option)
        {
            Caption = 'Source Subtype';
            OptionCaption = '0,1,2,3,4,5,6,7,8,9,10';
            OptionMembers = "0","1","2","3","4","5","6","7","8","9","10";
        }
        field(3; "Source ID"; Code[20])
        {
            Caption = 'Document No.';
            NotBlank = true;
            TableRelation =
                    if ("Source Type" = const(37)) "Sales Line"."Document No."
            else if ("Source Type" = const(39)) "Purchase Line"."Document No.";
        }
        field(4; "Source Batch Name"; Code[10])
        {
            Caption = 'Source Batch Name';
        }
        field(5; "Source Prod. Order Line"; Integer)
        {
            Caption = 'Source Prod. Order Line';
        }
        field(6; "Source Ref. No."; Integer)
        {
            Caption = 'Line No.';
        }

        field(7; "Source SystemId"; Guid)
        {
            Caption = 'Source System id';
            NotBlank = true;
            TableRelation =
                    if ("Source Type" = const(37)) "Sales Line".SystemId
            else if ("Source Type" = const(39)) "Purchase Line".SystemId;
        }

        field(15; "Length Actual"; Decimal)
        {
            Caption = 'Length Actual';
        }

        field(8; "Length In order Unit"; Decimal)
        {
            Caption = 'Length Ordered';
        }

        field(9; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item;
        }
        field(10; "Lot No."; Code[50])
        {
            Caption = 'Lot No.';

            trigger OnValidate()
            var
                CuttingOrderProcessor: Codeunit "I4C Len Cutting Order Process";
                ReservEntry: Record "Reservation Entry";
            begin

                if xRec.FindLastReservEntryWithLotNo(ReservEntry, xRec."Lot No.") then begin
                    ReservEntry.Validate("Lot No.", Rec."Lot No.");
                    ReservEntry.Modify(true);
                end;
            end;
        }

        field(11; "Post"; Boolean)
        {
            Caption = 'Post';
        }

        field(12; "Invoice"; Boolean)
        {
            Caption = 'Invoice';
        }

        field(13; "Location Code"; Code[10])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Sales Line"."Location Code" where(SystemId = field("Source SystemId")));
            ObsoleteState = Removed;
            ObsoleteReason = 'Method is added to find the Location code of a length';
        }

        field(16; "Tolerance Type"; Enum "I4C Tolerance Type")
        {
            Caption = 'Tolerance Type';
            DataClassification = CustomerContent;
            trigger OnValidate()
            begin
                if ("Source Type" = Database::"Sales Line") and ("Lot No." <> '') then
                    Error(CannotEditTolerance);
            end;
        }

        field(17; "Under Delivery"; Integer)
        {
            Caption = 'Under Delivery';
            DataClassification = CustomerContent;
            Editable = true;
            trigger OnValidate()
            begin
                if ("Tolerance Type" = "Tolerance Type"::"Min/Max") then begin

                    if ("Under Delivery" > "Length In order Unit") then
                        Error(CannotUpdateUnderAndOverDeliveryForMinMax);
                end
                else if ("Tolerance Type" = "Tolerance Type"::Exact) then begin
                    if ("Under Delivery" > 0) then
                        Error(CannotUpdateUnderAndOverDeliveryForExact);
                end
                else begin
                    if ("Under Delivery" > 100) then
                        Error(CannotUpdateUnderAndOverDeliveryForPercent);
                end;
            end;
        }

        field(18; "Over Delivery"; Integer)
        {
            Caption = 'Over Delivery';
            DataClassification = CustomerContent;
            Editable = true;
            trigger OnValidate()
            begin
                if ("Tolerance Type" = "Tolerance Type"::"Min/Max") then begin

                    if ("Over Delivery" > "Length In order Unit") then
                        Error(CannotUpdateUnderAndOverDeliveryForMinMax);
                end
                else if ("Tolerance Type" = "Tolerance Type"::Exact) then begin
                    if ("Over Delivery" > 0) then
                        Error(CannotUpdateUnderAndOverDeliveryForExact);
                end
                else begin
                    if ("Over Delivery" > 100) then
                        Error(CannotUpdateUnderAndOverDeliveryForPercent);
                end;
            end;
        }

        field(19; "Reservation Entry No"; Integer)
        {
            Caption = 'Reservation Entry No';
            Editable = false;
            DataClassification = ToBeClassified;
        }
        field(20; "Status Issue"; Enum "I4C Length Status Issue")
        {
            Caption = 'Length Status';
            DataClassification = CustomerContent;
        }

        field(21; "Status Receipt"; Enum "I4C Length Status Receipt")
        {
            Caption = 'Length Status';
            DataClassification = CustomerContent;
        }

        field(22; "Is Cutting Required"; Boolean)
        {
            Caption = 'Requires Cutting?';
            DataClassification = CustomerContent;
            Editable = false;
        }

        field(23; "Is Start Length"; Boolean)
        {
            Caption = 'Is Start Length?';
            DataClassification = CustomerContent;
            Editable = true;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }

        key(Identification;
        "Source Type",
                    "Source Subtype",
                    "Source ID",
                    "Source Ref. No.",
                    "Source Prod. Order Line",
                    "Source Batch Name",
                    "Lot No.")
        {

        }
    }

    trigger OnDelete()
    begin

        if ("Status Issue" <> "Status Issue"::Open) then
            Error(CannotDeleteLengthHavingStatus, "Status Issue");

        if ("Status Receipt" <> "Status Receipt"::Open) then
            Error(CannotDeleteLengthHavingStatus, "Status Receipt");
    end;

    procedure GetTotalLengthFromTypeAndSourceSystemId(
        sourceType: Integer;
        sourceSystemId: Guid): Decimal
    var
        lengths: Record "I4C Lengths";
    begin
        lengths.SetRange("Source Type", sourceType);
        lengths.SetRange("Source SystemId", sourceSystemId);

        lengths.CalcSums("Length Actual"); // This calculates the total sum of the "Length" field
        exit(lengths."Length Actual");     // Returns the sum
    end;

    procedure GetTotalLengthForInvoicingFromTypeAndSourceSystemId(
        sourceType: Integer;
        sourceSystemId: Guid): Decimal
    var
        lengths: Record "I4C Lengths";
    begin
        lengths.SetRange("Source Type", sourceType);
        lengths.SetRange("Source SystemId", sourceSystemId);
        lengths.SetRange(Invoice, true);

        lengths.CalcSums("Length In order Unit"); // This calculates the total sum of the "Length" field
        exit(lengths."Length In order Unit");     // Returns the sum
    end;

    procedure GetTotalLengthForPostingFromTypeAndSourceSystemId(
        sourceType: Integer;
        sourceSystemId: Guid): Decimal
    var
        lengths: Record "I4C Lengths";
    begin
        lengths.SetRange("Source Type", sourceType);
        lengths.SetRange("Source SystemId", sourceSystemId);
        lengths.SetRange(Post, true);

        lengths.CalcSums("Length In order Unit"); // This calculates the total sum of the "Length" field
        exit(lengths."Length In order Unit");     // Returns the sum
    end;

    procedure GetTotalOpenQtyForPostingFromTypeAndSystemId(
        SourceType: Integer;
        SourceSystemId: Guid): Decimal
    var
        Lengths: Record "I4C Lengths";
    begin
        Lengths.SetRange("Source Type", SourceType);
        Lengths.SetRange("Source SystemId", SourceSystemId);
        Lengths.SetRange(Post, true);
        Lengths.SetRange("Status Receipt", "I4C Length Status Receipt"::Open);

        Lengths.CalcSums("Length Actual"); // This calculates the total sum of the "Length" field
        exit(Lengths."Length Actual");     // Returns the sum
    end;

    procedure SetSourceFilter(SourceType: Integer; SourceSubtype: Integer; SourceID: Code[20]; SourceRefNo: Integer; SourceKey: Boolean)
    begin
        if SourceKey then
            SetCurrentKey(
              "Source ID", "Source Ref. No.", "Source Type", "Source Subtype",
              "Source Batch Name", "Source Prod. Order Line");
        SetRange("Source Type", SourceType);
        if SourceSubtype >= 0 then
            SetRange("Source Subtype", SourceSubtype);
        SetRange("Source ID", SourceID);
        if SourceRefNo >= 0 then
            SetRange("Source Ref. No.", SourceRefNo);

        //OnAfterSetSourceFilter(Rec, SourceType, SourceSubtype, SourceID, SourceRefNo, SourceKey);
    end;

    procedure SetSourceFilter(SourceBatchName: Code[10]; SourceProdOrderLine: Integer)
    begin
        SetRange("Source Batch Name", SourceBatchName);
        SetRange("Source Prod. Order Line", SourceProdOrderLine);
    end;

    procedure FindDemandReservEntry(
        var ReservationEntry: Record "Reservation Entry"): Boolean
    begin
        clear(ReservationEntry);

        if 0 <> "Reservation Entry No" then
            exit(ReservationEntry.Get("Reservation Entry No", false))
        else
            exit(false);
    end;

    procedure FindLastReservEntryWithLotNo(
        var ReservEntry: Record "Reservation Entry";
        LotNo: Code[50];
        Qty: Decimal): Boolean
    begin
        clear(ReservEntry);

        if IsIssue() then
            Qty := -Qty;

        ReservEntry.SetSourceFilter(
                                "Source Type",
                                "Source Subtype",
                                "Source ID",
                                "Source Ref. No.",
                                false);
        ReservEntry.SetSourceFilter("Source Batch Name", "Source Prod. Order Line");

        if (LotNo <> '') then
            ReservEntry.SetFilter("Lot No.", LotNo);

        ReservEntry.SetRange("Quantity (Base)", Qty);

        ReservEntry.SetCurrentKey("Entry No.");

        exit(ReservEntry.FindLast());
    end;

    procedure FindLastReservEntryWithLotNo(
        var
            ReservEntry: Record "Reservation Entry";
            LotNo: Code[50]): Boolean
    begin
        clear(ReservEntry);

        ReservEntry.SetSourceFilter(
                                "Source Type",
                                "Source Subtype",
                                "Source ID",
                                "Source Ref. No.",
                                false);
        ReservEntry.SetSourceFilter("Source Batch Name", "Source Prod. Order Line");

        if (LotNo <> '') then
            ReservEntry.SetFilter("Lot No.", LotNo);

        ReservEntry.SetCurrentKey("Entry No.");

        exit(ReservEntry.FindLast());
    end;

    procedure FindByTypeAndSystemId(
        Type: Integer;
        SystemId: Guid;
        ForUpdate: Boolean
    ): Boolean
    begin
        Reset();
        SetRange("Source Type", Type);
        SetRange("Source SystemId", SystemId);

        exit(FindSet(ForUpdate));
    end;

    procedure GetItem(): Record Item
    var
        Item: Record Item;
    begin
        //TestField("No.");
        Item.Get("Item No.");
        exit(Item);
    end;

    trigger OnModify()
    var
    begin
        if Rec.IsTemporary() then
            exit;

        handleFieldChanges(Rec, xRec);
    end;

    procedure handleFieldChanges(var Rec: Record "I4C Lengths"; var xRec: Record "I4C Lengths")
    var
        LengthUpdateHandler: Codeunit "I4C Length Update Handler";
        ToleranceType: Enum "I4C Tolerance Type";
        xLengths: Record "I4C Lengths";
    begin
        xLengths.Get(Rec."Entry No.");

        ToleranceType := ToleranceType::Exact;

        if (Rec."Tolerance Type" = ToleranceType)
        and (xRec."Tolerance Type" <> ToleranceType) then begin
            Rec."Under Delivery" := 0;
            Rec."Over Delivery" := 0;
        end;
    end;

    procedure GetOverDeliveryValue(): Decimal
    var
        BaseQty: Decimal;
        ReturnValue: Decimal;
    begin
        BaseQty := abs("Length In order Unit");

        case "Tolerance Type" of
            "I4C Tolerance Type"::"Min/Max":
                ReturnValue := BaseQty + "Over Delivery";
            "I4C Tolerance Type"::Percentage:
                ReturnValue := BaseQty + (baseQty * "Over Delivery" / 100);
            else
                ReturnValue := BaseQty;
        end;

        exit(ReturnValue);
    end;

    procedure GetUnderDeliveryValue(): Decimal
    var
        BaseQty: Decimal;
        ReturnValue: Decimal;
    begin
        BaseQty := abs("Length In order Unit");

        case "Tolerance Type" of
            "I4C Tolerance Type"::"Min/Max":
                ReturnValue := BaseQty - "Under Delivery";
            "I4C Tolerance Type"::Percentage:
                ReturnValue := BaseQty - (baseQty * "Under Delivery" / 100);
            else
                ReturnValue := BaseQty;
        end;

        exit(ReturnValue);
    end;

    procedure GetIssueStatusStyleText() StatusStyleText: Text
    begin

        case "Status Issue" of
            "Status Issue"::Open:
                StatusStyleText := '';
            "Status Issue"::ReservedOrdered:
                StatusStyleText := 'Strong';
            "Status Issue"::ReservedPhysical:
                StatusStyleText := 'Favorable';
            "Status Issue"::Shipped:
                StatusStyleText := 'Favorable';
        end;
    end;

    procedure IsCuttingRequired(): Boolean
    var
        DemandReservEntry: Record "Reservation Entry";
        ReservEntry: Record "Reservation Entry";
        ReservEntry2: Record "Reservation Entry";
        SurplusReservEntry: Record "Reservation Entry";
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin
        if ("Status Issue" <> "Status Issue"::ReservedPhysical) and ("Status Issue" <> "Status Issue"::ReservedOrdered) then
            exit(false);
        
        FindLastReservEntryWithLotNo(DemandReservEntry, "Lot No.");
        ReservEntry.Get(DemandReservEntry."Entry No.", true);

        case ReservEntry."Source Type" of
            Database::"Item Ledger Entry":
                begin
                    ItemLedgerEntry.Get(ReservEntry."Source Ref. No.");

                    ItemLedgerEntry.CalcFields("Reserved Quantity");

                    Clear(ReservEntry);
                    ItemLedgerEntry.SetReservationFilters(ReservEntry);
                    ReservEntry.SetRange("Reservation Status", ReservEntry."Reservation Status"::Reservation);
                    exit((ReservEntry.Count > 1) or (ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity" <> 0));
                end;
            Database::"Purchase Line",
            Database::"Prod. Order Line",
            Database::"Assembly Header":
                begin
                    ReservEntry2.SetSourceFilterFromReservEntry(ReservEntry);
                    ReservEntry2.SetRange("Lot No.", ReservEntry."Lot No.");
                    ReservEntry2.SetRange("Reservation Status", ReservEntry2."Reservation Status"::Reservation);

                    SurplusReservEntry.SetSourceFilterFromReservEntry(ReservEntry);
                    SurplusReservEntry.SetRange("Lot No.", ReservEntry."Lot No.");
                    SurplusReservEntry.SetRange("Reservation Status", SurplusReservEntry."Reservation Status"::Surplus);

                    exit((ReservEntry2.Count > 1) or ((SurplusReservEntry.FindFirst()) and (SurplusReservEntry."Quantity (Base)" <> 0)));

                end;
        end;

        exit(false);
    end;

    procedure GetVariantCode(): Code[10]
    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
    begin
        case "Source Type" of
            Database::"Sales Line":
                begin
                    if SalesLine.GetBySystemId(Rec."Source SystemId") then
                        exit(SalesLine."Variant Code");
                end;

            Database::"Transfer Line":
                begin
                    if TransferLine.GetBySystemId(Rec."Source SystemId") then
                        exit(TransferLine."Variant Code");
                end;

            Database::"Purchase Line":
                begin
                    if PurchaseLine.GetBySystemId(Rec."Source SystemId") then
                        exit(PurchaseLine."Variant Code");
                end;

            Database::"Prod. Order Line":
                begin
                    if ProdOrderLine.GetBySystemId(Rec."Source SystemId") then
                        exit(ProdOrderLine."Variant Code");
                end;

            Database::"Assembly Header":
                begin
                    if AssemblyHeader.GetBySystemId(Rec."Source SystemId") then
                        exit(AssemblyHeader."Variant Code");
                end;

            else
                Error('Handler not implemented for source type: %1', Rec."Source Type");
        end;
    end;

    procedure GetQtyPerUOM(): Decimal
    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
    begin
        case "Source Type" of
            Database::"Sales Line":
                begin
                    if SalesLine.GetBySystemId(Rec."Source SystemId") then
                        exit(SalesLine."Qty. per Unit of Measure");
                end;

            Database::"Transfer Line":
                begin
                    if TransferLine.GetBySystemId(Rec."Source SystemId") then
                        exit(TransferLine."Qty. per Unit of Measure");
                end;

            Database::"Purchase Line":
                begin
                    if PurchaseLine.GetBySystemId(Rec."Source SystemId") then
                        exit(PurchaseLine."Qty. per Unit of Measure");
                end;

            Database::"Prod. Order Line":
                begin
                    if ProdOrderLine.GetBySystemId(Rec."Source SystemId") then
                        exit(ProdOrderLine."Qty. per Unit of Measure");
                end;

            Database::"Assembly Header":
                begin
                    if AssemblyHeader.GetBySystemId(Rec."Source SystemId") then
                        exit(AssemblyHeader."Qty. per Unit of Measure");
                end;

            else
                Error('Handler not implemented for source type: %1', Rec."Source Type");
        end;
    end;

    procedure GetLocationCode(): Code[10]
    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
    begin
        case Rec."Source Type" of
            Database::"Sales Line":
                begin
                    if SalesLine.GetBySystemId(rec."Source SystemId") then
                        exit(SalesLine."Location Code");
                end;
            database::"Transfer Line":
                begin
                    if TransferLine.GetBySystemId(rec."Source SystemId") then
                        exit(TransferLine."Transfer-from Code");
                end;
            Database::"Purchase Line":
                begin
                    if PurchaseLine.GetBySystemId(rec."Source SystemId") then
                        exit(PurchaseLine."Location Code");
                end;
            Database::"Prod. Order Line":
                begin
                    if ProdOrderLine.GetBySystemId(rec."Source SystemId") then
                        exit(ProdOrderLine."Location Code");
                end;
            database::"Assembly Header":
                begin
                    if AssemblyHeader.GetBySystemId(rec."Source SystemId") then
                        exit(AssemblyHeader."Location Code");
                end;
            else begin
                Error('Handler not implemented for source type: %1', Rec."Source Type");
            end;
        end;
    end;


    procedure IsIssue(): Boolean
    begin
        exit(("Source Type" = Database::"Sales Line") or ("Source Type" = Database::"Transfer Line"));
    end;

    procedure IsReciept(): Boolean
    begin
        exit(("Source Type" = Database::"Prod. Order Line") or ("Source Type" = Database::"Transfer Line") or ("Source Type" = Database::"Purchase Line"));
    end;

    procedure IsTransfer(): Boolean
    begin
        exit("Source Type" = Database::"Transfer Line");
    end;

    procedure IsSalesQuote(): Boolean
    begin
        exit(("Source Type" = Database::"Sales Line") and (Rec."Source Subtype" = "Sales Document Type"::Quote.AsInteger()));
    end;

    procedure IsProduction(): Boolean
    begin
        exit("Source Type" = Database::"Prod. Order Line");
    end;

    procedure GetUnderDeliveryValueInBaseUnits(): Decimal
    begin
        exit(CalcBaseQty(
                GetUnderDeliveryValue(),
                'Under Delivery Value',
                'Under Delivery Value(Base)'));
    end;

    procedure GetOverDeliveryValueInBaseUnits(): Decimal
    begin
        exit(CalcBaseQty(
                GetOverDeliveryValue(),
                'Over Delivery Value',
                'Over Delivery Value(Base)'));
    end;

    procedure GetLengthActualInBaseUnits(): Decimal
    begin
        exit(CalcBaseQty(
                "Length Actual",
                'Length Actual',
                'Length Actual(Base)'
        ));
    end;

    procedure CalcBaseQty(Qty: Decimal; FromFieldName: Text; ToFieldName: Text): Decimal
    var
        SalesLine: Record "Sales Line";
        purchaseLine: Record "Purchase Line";
        prodOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
        TransferLine: Record "Transfer Line";
    begin
        case "Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId("Source SystemId") then
                    exit(SalesLine.CalcBaseQty(Qty, FromFieldName, ToFieldName));
            Database::"Purchase Line":
                if purchaseLine.GetBySystemId("Source SystemId") then
                    exit(purchaseLine.CalcBaseQty(Qty, FromFieldName, ToFieldName));
            Database::"Prod. Order Line":
                if prodOrderLine.GetBySystemId("Source SystemId") then
                    exit(prodOrderLine.I4CCalcBaseQty(Qty, FromFieldName, ToFieldName));
            Database::"Transfer Line":
                if TransferLine.GetBySystemId("Source SystemId") then
                    exit(TransferLine.I4CCalcBaseQty(Qty, FromFieldName, ToFieldName));
            Database::"Assembly Header":
                if AssemblyHeader.GetBySystemId("Source SystemId") then
                    exit(AssemblyHeader.I4CCalcBaseQty(Qty, FromFieldName, ToFieldName));

        end;

        Error(OrderTypeNotSupportedForLenMgmt, "Source Type");
    end;

    procedure SetReservationEntry(var ReservEntry: Record "Reservation Entry")
    var
        salesLine: Record "Sales Line";
        purchaseLine: Record "Purchase Line";
        prodOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
        TransferLine: Record "Transfer Line";
    begin
        case "Source Type" of
            Database::"Sales Line":
                if salesLine.GetBySystemId("Source SystemId") then
                    salesLine.SetReservationEntry(ReservEntry);
            Database::"Purchase Line":
                if purchaseLine.GetBySystemId("Source SystemId") then
                    purchaseLine.SetReservationEntry(ReservEntry);
            Database::"Prod. Order Line":
                if prodOrderLine.GetBySystemId("Source SystemId") then
                    prodOrderLine.SetReservationEntry(ReservEntry);
            Database::"Assembly Header":
                if AssemblyHeader.GetBySystemId("Source SystemId") then
                    AssemblyHeader.SetReservationEntry(ReservEntry);
            Database::"Transfer Line":
                if TransferLine.GetBySystemId("Source SystemId") then
                    TransferLine.SetReservationEntry(ReservEntry, "transfer direction"::Outbound);
            else
                Error(OrderTypeNotSupportedForLenMgmt, "Source Type");
        end;
    end;

    procedure GetSource(): Variant
    var
        SalesLine: Record "Sales Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
        TransferLine: Record "Transfer Line";
    begin
        case "Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId("Source SystemId") then
                    exit(SalesLine);
            Database::"Purchase Line":
                if PurchaseLine.GetBySystemId("Source SystemId") then
                    exit(PurchaseLine);
            Database::"Prod. Order Line":
                if ProdOrderLine.GetBySystemId("Source SystemId") then
                    exit(ProdOrderLine);
            Database::"Assembly Header":
                if AssemblyHeader.GetBySystemId("Source SystemId") then
                    exit(AssemblyHeader);
            Database::"Transfer Line":
                if TransferLine.GetBySystemId("Source SystemId") then
                    exit(TransferLine);
        end;

        Error(OrderTypeNotSupportedForLenMgmt, "Source Type");
    end;

    procedure GetQtyNeededInBaseUnits(ProdOrderComponent: Record "Prod. Order Component"; IsStartLength: Boolean): Decimal
    begin
        if not ProdOrderComponent.IsEmpty() then
            exit(ProdOrderComponent.I4CGetNeededQtyBase(GetLengthActualInBaseUnits(), IsStartLength));

        exit(0);
    end;

    procedure GetQtyNeeded(
        ProdOrderComponent: Record "Prod. Order Component";
        IsStartLength: Boolean): Decimal
    begin
        if not ProdOrderComponent.IsEmpty() then
            exit(ProdOrderComponent.I4CGetNeededQty("Length Actual", IsStartLength));

        exit(0);
    end;

    procedure IsLengthEditable(): Boolean
    begin

        exit(("Status Issue" = "I4C Length Status Issue"::Open) or ("Status Issue" = "I4C Length Status Issue"::QuotationIssue));
    end;

    var
        CannotEditTolerance: Label 'Cannot edit Tolerance Type post reservation.';
        CannotDeleteLengthHavingStatus: Label 'Cannot delete length with status %1';
        CannotUpdateUnderAndOverDeliveryForMinMax: Label 'The value is greater than Length In Ordered';
        CannotUpdateUnderAndOverDeliveryForPercent: Label 'The value should not be greater than 100';
        OrderTypeNotSupportedForLenMgmt: label 'Source Type %1 is not supported for length management';
        CannotUpdateUnderAndOverDeliveryForExact: Label 'Under Delivery and Over Delivery must be zero for Exact Tolerance Type';
}