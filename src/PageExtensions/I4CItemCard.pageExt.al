/// <summary>
/// PageExtension I4C ItemCard Extension (ID 50113) extends Record Item Card.
/// </summary>
pageextension 50113 "I4C ItemCard Extension" extends "Item Card"
{
    layout
    {
        addbefore(VariantMandatoryDefaultYes)
        {
            field(I4CIsLengthItem; Rec."I4C Is Length Item")
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    SetMakeEditable();
                    CurrPage.Update(false);
                end;
            }
            field(I4CFixedLength; Rec."I4C Fixed Length")
            {
                ApplicationArea = All;
                Editable = MakeEditable;
            }
            field(I4CUnit; Rec."I4C Base Unit of Measure")
            {
                ApplicationArea = All;
                Editable = MakeEditable;
            }
        }
    }
    actions
    {
        addlast(Navigation_Item)
        {
            action(RelatedItems)
            {
                Caption = 'Related Items';
                ApplicationArea = All;
                Image = Item;

                trigger OnAction()
                var
                    RelatedItems: Record "I4C Related Items";
                begin
                    RelatedItems.Reset();
                    RelatedItems.SetRange("Item No.", Rec."No.");

                    PAGE.RunModal(Page::"I4C Related Items", RelatedItems);
                end;
            }
        }

        addafter("Cost Shares_Promoted")
        {
            actionref(RelatedItems_Promoted; RelatedItems)
            {

            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        SetMakeEditable();
    end;

    local procedure SetMakeEditable()
    begin
        MakeEditable := not Rec."I4C Is Length Item";
    end;

    var
        MakeEditable: Boolean;
}