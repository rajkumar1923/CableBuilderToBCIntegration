table 50112 "I4C Len Cutting Input Len"
{
    Caption = 'Length Cutting Input Len';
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

        field(4; "Lot No."; Code[50])
        {
            Caption = 'Lot No.';
            Editable = false;
        }

        field(5; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            Editable = false;
        }

        field(6; "No. of Cuts"; Integer)
        {
            Caption = 'No. of Cuts';
            Editable = false;
        }

        field(7; "Selected"; Boolean)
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

        key(SessionLot; "Session Id", "Item No.", "Lot No.")
        {

        }
    }
}
