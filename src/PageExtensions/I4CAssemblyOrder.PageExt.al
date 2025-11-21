pageextension 50102 "I4C Assembly Order Ext" extends "Assembly Order"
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

        modify("Quantity to Assemble")
        {
            Editable = not IsLengthItem;

            trigger OnDrillDown()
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

        addbefore("Posting Date")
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
            field("I4C Reference No."; Rec."I4C Reference Number")
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(ShowCuttingLengths)
            {
                ApplicationArea = All;
                Caption = 'Lengths';
                Image = View;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.Reset();
                    Lengths.SetRange("Source Type", Database::"Assembly Header");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Page.RunModal(Page::"I4C Length View", Lengths);
                end;
            }
        }

        addafter(ShowAvailability_Promoted)
        {
            actionref(ShowCuttingLengths_Promoted; ShowCuttingLengths)
            {
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Item: Record Item;
    begin
        if (Rec."Item No." <> xrec."Item No.") then begin
            Item.Get(Rec."Item No.");
            IsLengthItem := Item."I4C Is Length Item";
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Item: Record Item;
    begin
        if Rec."Item No." <> '' then begin
            Item.Get(Rec."Item No.");

            IsLengthItem := Item."I4C Is Length Item";
        end
        else begin
            IsLengthItem := false;
        end;
    end;

    var
        IsLengthItem: Boolean;
}
