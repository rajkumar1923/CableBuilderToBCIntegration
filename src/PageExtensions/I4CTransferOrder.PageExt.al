/// <summary>
/// PageExtension I4C Sales Order Ext (ID 50103) extends Record Sales Order.
/// </summary>
pageextension 50121 "I4C Transfer Order Ext" extends "Transfer Order"
{
    layout
    {
        addfirst(FactBoxes)
        {
            part(I4CLengthSummaryFactbox; "I4C TransferLenSummary Factbox")
            {
                ApplicationArea = Suite;
                Provider = TransferLines;
                SubPageLink = "Document No." = field("Document No."),
                              "Line No." = field("Line No.");
            }
        }
    }
}