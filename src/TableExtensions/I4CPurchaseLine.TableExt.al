tableextension 50101 "I4C Purchase Line Ext" extends "Purchase Line"
{
    fields
    {

        field(50102; "I4C Num Of Lengths"; Integer)
        {
            Caption = 'Number';
            ToolTip = 'Specify the number of lengths.';
            DataClassification = CustomerContent;
            MinValue = 0;

            trigger OnValidate()
            begin
                if (((Rec."I4C Num Of Lengths" > 0)
                and (Rec."I4c Length" <> 0))
                or ((xRec."I4C Num Of Lengths" > 0)
                and (xRec."I4c Length" <> 0))) then begin
                    Rec.Quantity := Rec.Quantity + (Rec."I4C Length" * Rec."I4C Num Of Lengths") - (xRec."I4C Length" * xRec."I4C Num Of Lengths");
                    Rec.Validate(Quantity, Rec.Quantity);
                end;
            end;
        }
        field(50103; "I4C Length"; Decimal)
        {
            Caption = 'Length';
            Tooltip = 'Specify the length quantity.';
            DataClassification = CustomerContent;
            MinValue = 0;

            trigger OnValidate()
            begin
                if (((Rec."I4C Num Of Lengths" > 0)
                and (Rec."I4C Length" <> 0))
                or ((xRec."I4C Num Of Lengths" > 0)
                and (xRec."I4C Length" <> 0))) then begin
                    Rec.Quantity := Rec.Quantity + (Rec."I4C Length" * Rec."I4C Num Of Lengths") - (xRec."I4C Length" * xRec."I4C Num Of Lengths");
                    Rec.Validate(Quantity, Rec.Quantity);
                end;
            end;
        }
    }

    keys
    {
        // Add changes to keys here         
    }

    fieldgroups
    {
        // Add changes to field groups here
    }
}