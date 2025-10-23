pageextension 50112 "I4C PurchaseOrderSubForm Ext" extends "Purchase Order Subform"
{
    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                Editable = isLengthItem;
                BlankZero = true;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                Editable = isLengthItem;
                BlankZero = true;
            }

        }

        modify(Quantity)
        {
            Editable = not isLengthItem;
        }

        modify("Qty. to Receive")
        {
            Editable = not isLengthItem;

            trigger OnAssistEdit()
            var
                IsHandled: Boolean;
                RecRef: RecordRef;
                LengthHandler: Codeunit "I4C Length Posting Handler";
            begin
                IsHandled := false;

                if IsHandled then
                    exit;

                if IsLengthItem then begin
                    RecRef.GetTable(Rec);
                    LengthHandler.ProcessPosting(RecRef);
                    CurrPage.Update();
                end;
            end;
        }

        modify("Qty. to Invoice")
        {
            Editable = not isLengthItem;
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
                Enabled = isLengthItem;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.SetRange("Source Type", Database::"Purchase Line");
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
            isLengthItem := item."I4C Is Length Item";
        end;

    end;

    trigger OnAfterGetCurrRecord()
    var
        item: Record Item;
    begin
        if Rec."No." <> '' then begin
            item.Get(Rec."No.");

            isLengthItem := item."I4C Is Length Item";
        end
        else begin
            isLengthItem := false;
        end;
    end;

    var
        isLengthItem: Boolean;
}