page 50147 "I4C Cable Parameters"
{
    PageType = Card;
    SourceTable = "I4C Cable Parameters";
    Caption = 'Cable parameters';
    UsageCategory = Administration;
    ApplicationArea = All;
    DataCaptionExpression = 'Cable Parameters';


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

    var
        NoteTxt: Label 'Fields will be added soon';
}
