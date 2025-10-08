table 50113 "I4C Len Cutting Output Len"
{
    Caption = 'Length Cutting Output Len';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Session Id"; Guid)
        {
            Caption = 'Session Id';
        }

        field(2; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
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

        field(13; "Selected"; Boolean)
        {
            Caption = 'Select';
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
