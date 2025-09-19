/// <summary>
/// PageExtension I4C ItemCard Extension (ID 50113) extends Record Item Card.
/// </summary>
pageextension 50113 "I4C ItemCard Extension" extends "Item Card"
{
    layout
    {
        addbefore(VariantMandatoryDefaultYes)
        {
            field(I4CIslengthItem; Rec."I4C Is Length Item")
            {
                ApplicationArea = All;
            }
        }
    }
}