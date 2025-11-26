table 50147 "I4C Supply"
{
    DataClassification = CustomerContent;
    TableType = Temporary;
    Caption = 'Supply';

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
        }

        field(2; "Order Type"; Text[40])
        {
            Caption = 'Order Type';
        }

        field(3; "Document No"; Code[20])
        {
            Caption = 'Document No.';
            NotBlank = true;
        }

        field(4; "Source Type"; Integer)
        {
            Caption = 'Source Type';
        }
        
        field(5; "Source Subtype"; Option)
        {
            Caption = 'Source Subtype';
            OptionCaption = '0,1,2,3,4,5,6,7,8,9,10';
            OptionMembers = "0","1","2","3","4","5","6","7","8","9","10";
        }
        field(6; "Source ID"; Code[20])
        {
            NotBlank = true;
        }
        field(7; "Source Batch Name"; Code[10])
        {
            Caption = 'Source Batch Name';
        }
        field(8; "Source Prod. Order Line"; Integer)
        {
            Caption = 'Source Prod. Order Line';
        }
        field(9; "Source Ref. No."; Integer)
        {
            Caption = 'Line No.';
        }

        field(10; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item;
        }
        field(11; "Lot No."; Code[50])
        {
            Caption = 'Lot No.';
        }

        field(12; "Location Code"; Code[10])
        {
        }

        field(13; "Variant Code"; Code[10])
        {
        }

        field(14; "Qty. per UOM"; Decimal)
        {
        }

        field(15; "Available Quantity"; Decimal)
        {
            Caption = 'Available Quantity';
        }

        field(16; "Remaining Quantity"; Decimal)
        {
            Caption = 'Total Quantity';
        }

        field(17; "Reserved Quantity"; Decimal)
        {
            Caption = 'Reserved Quantity';
        }
        field(18; "Source SystemId"; Guid)
        {
            Caption = 'Source SystemId';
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

    procedure InitSourceFields(
        SourceType: Integer; 
        SourceSubtype: Option; 
        SourceID: Code[20]; 
        SourceRefNo: Integer; 
        SourceBatchName: Code[10]; 
        SourceProdOrderLine: Integer;
        LotNo: Code[50])
    begin
        "Source Type" := SourceType;
        "Source Subtype" := SourceSubtype;
        "Source ID" := SourceID;
        "Source Ref. No." := SourceRefNo;
        "Source Batch Name" := SourceBatchName;
        "Source Prod. Order Line" := SourceProdOrderLine;
        "Lot No." := LotNo;
    end;

    procedure SetSourceFilter(
        SourceType: Integer; 
        SourceSubtype: Option; 
        SourceID: Code[20]; 
        SourceRefNo: Integer; 
        SourceKey: Boolean)
    begin
        if SourceKey then
            SetCurrentKey(
                "Source ID",
                "Source Ref. No.", 
                "Source Type",
                "Source Subtype",
                "Source Batch Name",
                "Source Prod. Order Line");

        SetRange("Source Type", SourceType);

        if SourceSubtype >= 0 then
            SetRange("Source Subtype", SourceSubtype);

        SetRange("Source ID", SourceID);
        
        if SourceRefNo >= 0 then
            SetRange("Source Ref. No.", SourceRefNo);
    end;

    procedure SetSourceFilter(
        SourceBatchName: Code[10]; 
        SourceProdOrderLine: Integer)
    begin
        SetRange("Source Batch Name", SourceBatchName);
        SetRange("Source Prod. Order Line", SourceProdOrderLine);
    end;

    procedure RefreshQty()
    var
        Supply: Codeunit "I4C Supply Population Mgt";
        ItemLedgerEntry : Record "Item Ledger Entry";
        ReservEntry : Record "Reservation Entry";
    begin
        case Rec."Source Type" of
            Database::"Item Ledger Entry":
                begin 
                    ItemLedgerEntry.Get(Rec."Source Ref. No.");

                    Rec."Remaining Quantity" := ItemLedgerEntry."Remaining Quantity";
                    ItemLedgerEntry.GetReservationQty(Rec."Reserved Quantity", Rec."Available Quantity");
                    Rec.Modify(false);
                end;
            Database::"Purchase Line",
            Database::"Prod. Order Line",
            Database::"Assembly Header":
                begin
                    ReservEntry.I4CFilterSurplusEntriesFromSupply(
                        Rec."Source Type",
                        Rec."Source Subtype",
                        Rec."Source ID",
                        Rec."Source Ref. No.",
                        false,
                        Rec."Source Batch Name",
                        Rec."Source Prod. Order Line",
                        Rec."Lot No.");
                
                    if ReservEntry.FindFirst() then begin
                        Rec.ComputeQuantitiesFromReservEntry(
                            ReservEntry, 
                            Rec."Remaining Quantity", 
                            Rec."Reserved Quantity", 
                            Rec."Available Quantity");

                        Rec.Modify(false);
                    end
                    else
                        Rec."Available Quantity" := 0;
                        Rec."Reserved Quantity" := Rec."Remaining Quantity" - Rec."Available Quantity";
                        Rec.Modify(false);
                end;
        end;
    end;

    
    procedure InsertSupply(
        NextEntryNo: Integer;
        OrderType: Text[40];
        DocumentNo: Code[20];
        SourceType: Integer;
        SourceSubtype: Option;
        SourceID: Code[20];
        SourceRefNo: Integer;
        SourceBatchName: Code[10];
        SourceProdOrderLine: Integer;
        ItemNo: Code[20];
        LotNo: Code[50];
        LocationCode: Code[10];
        VariantCode: Code[10];
        QtyPerUOM: Decimal;
        TotalQty: Decimal;
        ReservedQty: Decimal;
        AvailableQty: Decimal)
    var
    begin
        Init();

        "Entry No." := NextEntryNo;
        "Order Type" := OrderType;
        "Document No" := DocumentNo;

        InitSourceFields(
            SourceType, 
            SourceSubtype, 
            SourceID, 
            SourceRefNo, 
            SourceBatchName, 
            SourceProdOrderLine, 
            LotNo);
        
        "Item No." := ItemNo;

        "Location Code" := LocationCode;
        "Variant Code" := VariantCode;
        "Qty. per UOM" := QtyPerUOM;

        "Remaining Quantity" := TotalQty;
        "Reserved Quantity" := ReservedQty;
        "Available Quantity" := AvailableQty;

        Insert(true);
    end;

    procedure FindFromReservEntry(
        ReservEntry: Record "Reservation Entry") : Boolean
    begin
        Rec.SetSourceFilter(
            ReservEntry."Source Type", 
            ReservEntry."Source Subtype", 
            ReservEntry."Source ID", 
            ReservEntry."Source Ref. No.", 
            false);

        Rec.SetSourceFilter(
            ReservEntry."Source Batch Name", 
            ReservEntry."Source Prod. Order Line");

        Rec.SetRange("Lot No.", ReservEntry."Lot No.");

        exit(Rec.FindFirst());
    end;

    
    procedure ComputeQuantitiesFromReservEntry(
        ReservEntry: Record "Reservation Entry";
        var TotalQty: Decimal;
        var ReservedQty: Decimal;
        var AvailableQty: Decimal)
    var
        ReservEntry2: Record "Reservation Entry";
    begin
        ReservEntry2.SetRange("Lot No.", ReservEntry."Lot No.");
        ReservEntry2.SetSourceFilterFromReservEntry(ReservEntry);
        ReservEntry2.SetRange(Positive, true);

        ReservEntry2.CalcSums("Quantity (Base)");

        TotalQty := ReservEntry2."Quantity (Base)";

        AvailableQty := ReservEntry."Quantity (Base)";
        ReservedQty := TotalQty - AvailableQty;
    end;
}
