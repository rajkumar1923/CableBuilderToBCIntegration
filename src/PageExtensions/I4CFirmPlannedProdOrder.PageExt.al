pageextension 50105 "I4C FirmPlannedProdOrder Ext" extends "Firm Planned Prod. Order"
{

    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = isLengthItem;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = isLengthItem;
            }
        }

        modify(Quantity)
        {
            Editable = not isLengthItem;
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        item: Record Item;
    begin
        if (Rec."Source No." <> xrec."Source No.") then begin
            item.Get(Rec."Source No.");
            isLengthItem := item."I4C Is Length Item";
        end;

    end;

    trigger OnAfterGetCurrRecord()
    var
        item: Record Item;
    begin
        if Rec."Source No." <> '' then begin
            item.Get(Rec."Source No.");

            isLengthItem := item."I4C Is Length Item";
        end
        else begin
            isLengthItem := false;
        end;
    end;

    var
        isLengthItem: Boolean;
}