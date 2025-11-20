tableextension 50103 "I4C Prod. Order Line Ext" extends "Prod. Order Line"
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

    procedure I4CCalcBaseQty(Qty: Decimal; FromFieldName: Text; ToFieldName: Text) Result: Decimal
    begin
        Result := UOMMgt.CalcBaseQty("Item No.", "Variant Code", "Unit of Measure Code", Qty, "Qty. per Unit of Measure", "Qty. Rounding Precision (Base)", FieldCaption("Qty. Rounding Precision"), FromFieldName, ToFieldName);
    end;

    procedure I4CGetTotalNeededQtyForSelectedLengths(ProdOrderComp: Record "Prod. Order Component"): Decimal
    var
        Lengths: Record "I4C Lengths";
        QtyNeeded: Decimal;
    begin
        Lengths.SetRange("Source Type", Database::"Prod. Order Line");
        Lengths.SetRange("Source SystemId", Rec.SystemId);
        Lengths.SetRange("Status Receipt", Lengths."Status Receipt"::Open);
        Lengths.SetRange(Post, true);

        if Lengths.FindSet() then begin
            repeat
                QtyNeeded += Lengths.GetQtyNeeded(ProdOrderComp, Lengths."Is Start Length");
            until Lengths.Next() = 0;
        end;

        exit(QtyNeeded);
    end;

    var
        Item: Record Item;
        UOMMgt: Codeunit "Unit of Measure Management";
}