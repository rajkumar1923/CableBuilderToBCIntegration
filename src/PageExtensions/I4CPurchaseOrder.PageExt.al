pageextension 50120 "I4C Purchase order" extends "Purchase Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(I4CLengthSummaryFactbox; "I4C PurchLengthSummary Factbox")
            {
                ApplicationArea = Suite;
                Provider = PurchLines;
                SubPageLink = "Document Type" = field("Document Type"),
                                "Document No." = field("Document No."),
                                "Line No." = field("Line No.");
            }
        }
    }
}