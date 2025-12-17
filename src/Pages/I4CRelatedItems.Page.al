page 50149 "I4C Related Items"
{
    SourceTable = "I4C Related Items";
    PageType = ListPart;
    Caption = ' ';
    ApplicationArea = All;
    Editable = true;

    layout
    {
        area(Content)
        {
            repeater(RelatedItemsGroup)
            {
                ShowCaption = false;

                field(RelatedItem; Rec."Related Item No.")
                {
                    ApplicationArea = All;
                    Caption = 'Related Item';
                }

                field(Item; Rec."Item No.")
                {
                    ApplicationArea = All;
                    Caption = 'Item';
                    Visible = false;
                }
            }
        }
    }

    // trigger OnAfterGetCurrRecord()
    // begin
    //     CurrPage.Update(false);
    // end;
}

