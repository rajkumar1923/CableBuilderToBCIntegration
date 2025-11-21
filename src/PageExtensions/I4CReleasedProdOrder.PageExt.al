pageextension 50108 "I4C ReleasedProdOrder Ext" extends "Released Production Order"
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

        addafter(Quantity)
        {
            field("I4C Is Cutting Order"; Rec."I4C Is Cutting Order")
            {
                ApplicationArea = All;
                Editable = false;
            }
            field("I4C Reference Type"; Rec."I4C Reference Type")
            {
                ApplicationArea = All;
                Editable = false;
            }
            field("I4C Reference Number"; Rec."I4C Reference Number")
            {
                ApplicationArea = All;
                Editable = false;
            }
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