pageextension 50115 "I4C SalesQuoateSubForm Ext" extends "Sales Quote Subform"
{
    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }
        }

        modify(Quantity)
        {
            Editable = not IsLengthItem;
        }

    }
    actions
    {
        addlast(Processing)
        {
            action(I4CViewLengths)
            {
                Caption = 'Lengths';
                ToolTip = 'Opens the form to view or manage length details of selected line.';
                ApplicationArea = All;
                Image = View;
                Enabled = IsLengthItem;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.SetRange("Source Type", Database::"Sales Line");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Lengths.FindSet();

                    Page.RunModal(Page::"I4C Length View", Lengths);
                end;
            }

        }
    }

    trigger OnModifyRecord(): Boolean
    var
        item: Record Item;
    begin
        if (Rec."No." <> xrec."No.") then begin
            item.Get(Rec."No.");
            IsLengthItem := item."I4C Is Length Item";
        end;

    end;

    trigger OnAfterGetCurrRecord()
    var
        item: Record Item;
    begin
        if Rec."No." <> '' then begin
            item.Get(Rec."No.");

            IsLengthItem := item."I4C Is Length Item";
        end
        else begin
            IsLengthItem := false;
        end;
    end;

    var
        IsLengthItem: Boolean;
}