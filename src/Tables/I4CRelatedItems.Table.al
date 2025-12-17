table 50115 "I4C Related Items"
{
    DataClassification = CustomerContent;
    DataPerCompany = true;
    Caption = 'Related items';

    fields
    {
        field(2; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No.";
        }

        field(4; "Related Item No."; Code[20])
        {
            Caption = 'Related Item No.';
            TableRelation = Item."No.";

            trigger OnValidate()
            begin
                if Rec."Item No." = Rec."Related Item No." then begin
                    Error(RelatedItemAndItemMatch);
                end;
            end;
        }
    }

    keys
    {
        key(PK; "Item No.", "Related Item No.")
        {
            Clustered = true;
        }
    }

    var
        RelatedItemAndItemMatch: Label 'Both Item and Related items cannot be same';
}