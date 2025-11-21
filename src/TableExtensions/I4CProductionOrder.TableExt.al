tableextension 50104 "I4C Production Order Ext" extends "Production Order"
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
                if ((Rec."I4C Num Of Lengths" > 0)
                and (xRec."I4C Num Of Lengths" > 0)) then begin
                    Rec.Quantity := (Rec."I4C Length" * Rec."I4C Num Of Lengths");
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
                if ((Rec."I4C Num Of Lengths" > 0)
                and (xRec."I4C Num Of Lengths" > 0)) then begin
                    Rec.Quantity := (Rec."I4C Length" * Rec."I4C Num Of Lengths");
                    Rec.Validate(Quantity, Rec.Quantity);
                end;
            end;
        }
        field(50104; "I4C Is Cutting Order"; Boolean)
        {
            Caption = 'Is Cutting Order';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }

        field(50105; "I4C Reference Type"; Integer)
        {
            Caption = 'Reference Type';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }
        field(50106; "I4C Reference Number"; Code[20])
        {
            Caption = 'Reference Number';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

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