table 50120 "I4C Related Item Output"
{
    Caption = 'Related Item Output';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }

        field(2; "Session Id"; Guid)
        {
            Caption = 'Session Id';
        }

        field(3; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item;
            Editable = false;
        }

        field(4; "Input Lot No."; Code[50])
        {
            Caption = 'Parent Lot No.';
            Editable = false;
        }

        field(5; "Length Entry No."; Integer)
        {
            Caption = 'Length Entry No.';
            Editable = false;
        }
        // Source length record id
        field(6; "Cut Length"; Decimal)
        {
            Caption = 'Cut Length';
            Editable = false;
        }

        field(7; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            Editable = false;
        }

        // Cutting target data
        field(10; "Output Lot No."; Code[50])
        {
            Caption = 'Lot No.';

            trigger OnValidate()
            var
                CuttingProcessor: Codeunit "I4C Length Cutting Processor";
            begin
                if CuttingProcessor.IsLotUsed("Item No.", "Output Lot No.") then
                    Error(LotAlreadyInUse, "Output Lot No.", "Item No.");
            end;
        }

        field(11; "Under Delivery"; Decimal)
        {
            Caption = 'Under Delivery';
            Editable = false;
        }

        field(12; "Over Delivery"; Decimal)
        {
            Caption = 'Over Delivery';
            Editable = false;
        }

        // Fields for non-length as demand
        field(13; "Source Type"; Integer)
        {
            Caption = 'Source Type';
        }

        field(14; "Source ID"; Code[20])
        {
            NotBlank = true;
        }

        field(15; "Source Ref. No."; Integer)
        {
            Caption = 'Line No.';
        }

        field(16; "Available Quantity"; Decimal)
        {
            Caption = 'Available Quantity';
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
        key(PK; "Entry No.")
        {
            Clustered = true;
        }

        key(SessionParent; "Session Id", "Item No.", "Output Lot No.")
        {

        }
    }

    var
        LotAlreadyInUse: Label 'Lot No. %1, Item %2 is already in use.';
}