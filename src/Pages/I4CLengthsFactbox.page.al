page 50123 "I4C Lengths FactBox"
{
    PageType = CardPart;
    SourceTable = "I4C Lengths";
    ApplicationArea = All;
    Caption = 'Details';

    layout
    {
        area(content)
        {

            field("Length In order Unit"; Rec."Length In order Unit")
            {
                ApplicationArea = All;
            }

            field("Length Actual"; Rec."Length Actual")
            {
                ApplicationArea = All;
            }

            field("Location Code"; Rec.GetLocationCode())
            {
                ApplicationArea = All;
            }

            group(Tolerance)
            {
                Caption = 'Tolerance Details';

                field("Tolerance Type"; Rec."Tolerance Type")
                {
                    ApplicationArea = All;
                }

                field("Under Delivery"; Rec."Under Delivery")
                {
                    ApplicationArea = All;
                    Editable = Rec."Tolerance Type" <> Rec."Tolerance Type"::Exact;
                }

                field("Over Delivery"; Rec."Over Delivery")
                {
                    ApplicationArea = All;
                    Editable = Rec."Tolerance Type" <> Rec."Tolerance Type"::Exact;
                }

                field("Under Delivery Value"; Rec.GetUnderDeliveryValue)
                {
                    Caption = 'Under Delivery Value';
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Over Delivery Value"; Rec.GetOverDeliveryValue)
                {
                    Caption = 'Over Delivery Value';
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }
}
