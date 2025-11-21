tableextension 50106 "I4C Assembly Header Ext" extends "Assembly Header"
{
    fields
    {
        field(50103; "I4C Num Of Lengths"; Integer)
        {
            Caption = 'Number';
            ToolTip = 'Specify the number of lengths.';
            DataClassification = CustomerContent;
            MinValue = 0;

            trigger OnValidate()
            begin
                if ("I4C Num Of Lengths" > 0) and ("I4C Length" > 0) then begin
                    if (((Rec."I4C Num Of Lengths" > 0)
                    and (Rec."I4C Length" <> 0))
                    or ((xRec."I4C Num Of Lengths" > 0)
                    and (xRec."I4C Length" <> 0))) then begin
                        Rec.Quantity := Rec.Quantity + (Rec."I4C Length" * Rec."I4C Num Of Lengths") - (xRec."I4C Length" * xRec."I4C Num Of Lengths");
                        Rec.Validate(Quantity, Rec.Quantity);
                    end;
                end;
            end;
        }

        field(50104; "I4C Length"; Decimal)
        {
            Caption = 'Length';
            Tooltip = 'Specify the length quantity.';
            DataClassification = CustomerContent;
            MinValue = 0;

            trigger OnValidate()
            begin
                if ("I4C Num Of Lengths" > 0) and ("I4C Length" > 0) then begin
                    if (((Rec."I4C Num Of Lengths" > 0)
                    and (Rec."I4C Length" <> 0))
                    or ((xRec."I4C Num Of Lengths" > 0)
                    and (xRec."I4C Length" <> 0))) then begin
                        Rec.Quantity := Rec.Quantity + (Rec."I4C Length" * Rec."I4C Num Of Lengths") - (xRec."I4C Length" * xRec."I4C Num Of Lengths");
                        Rec.Validate(Quantity, Rec.Quantity);
                    end;
                end;
            end;
        }
        field(50105; "I4C Is Cutting Order"; Boolean)
        {
            Caption = 'Is Cutting Order';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }

        field(50106; "I4C Reference Type"; Integer)
        {
            Caption = 'Reference Type';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }
        field(50107; "I4C Reference Number"; Code[20])
        {
            Caption = 'Reference Number';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }
    }

    procedure I4CCalcBaseQty(Qty: Decimal; FromFieldName: Text; ToFieldName: Text) Result: Decimal
    var
        UOMMgt: Codeunit "Unit of Measure Management";
    begin
        exit(UOMMgt.CalcBaseQty(
            "Item No.", "Variant Code", "Unit of Measure Code", Qty, "Qty. per Unit of Measure", "Qty. Rounding Precision (Base)", FieldCaption("Qty. Rounding Precision"), FromFieldName, ToFieldName));
    end;

    var
        UOMMgt: Codeunit "Unit of Measure Management";
}