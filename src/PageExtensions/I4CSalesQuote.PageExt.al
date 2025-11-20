/// <summary>
/// PageExtension I4C Sales Order Ext (ID 50103) extends Record Sales Order.
/// </summary>
pageextension 50116 "I4C Sales Quote Ext" extends "Sales Quote"
{
    layout
    {
        addfirst(FactBoxes)
        {
            part(I4CLengthSummaryFactbox; "I4C SLSQuoteLenSummary Factbox")
            {
                ApplicationArea = Suite;
                Provider = SalesLines;
                SubPageLink = "Document Type" = field("Document Type"),
                              "Document No." = field("Document No."),
                              "Line No." = field("Line No.");
            }
        }
    }
}