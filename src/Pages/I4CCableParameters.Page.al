page 50147 "I4C Cable Parameters"
{
    PageType = Card;
    SourceTable = "I4C Cable Parameters";
    Caption = 'Cable parameters';
    UsageCategory = Administration;
    ApplicationArea = All;
    DataCaptionExpression = 'Cable Parameters';
    InsertAllowed = false;
    DeleteAllowed = false;


    layout
    {
        area(content)
        {
            group(ContentCutting)
            {
                Caption = 'Cutting management';

                field("Cutting Using"; Rec."Cutting order creation")
                {
                    ApplicationArea = All;
                }

                field("Cutting Item No."; Rec."Cutting Item No.")
                {
                    Caption = 'Cutting template item';
                    ApplicationArea = All;
                }


            }

            // group(ContentDrum)
            // {
            //     Caption = 'Drum management';
            //     field(Note; NoteTxt)
            //     {
            //         ApplicationArea = All;
            //         Caption = 'Note';
            //         Editable = false;
            //     }
            // }
        }
    }

    trigger OnOpenPage()
    var
        Setup: Record "I4C Cable Parameters";
    begin
        Rec := Rec.GetOrCreate();
        CurrPage.Editable(true);
    end;

    var
        NoteTxt: Label 'Fields will be added soon';
}
