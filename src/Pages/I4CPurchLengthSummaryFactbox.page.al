page 50129 "I4C PurchLengthSummary Factbox"
{
    ApplicationArea = All;
    SourceTable = "Purchase Line";
    PageType = CardPart;
    Caption = 'Length Summary';

    layout
    {
        area(Content)
        {
            usercontrol(LengthBreakdownAddIn; I4CLengthBreakdownCtrl)
            {
                ApplicationArea = All;
                trigger ControlAddInReady()
                begin
                end;
            }
        }
    }
    trigger OnAfterGetCurrRecord()
    begin
        LoadBreakdown();
    end;

    local procedure LoadBreakdown()
    var
        JsonTxt: Text;
        LengthSummaryTree: Codeunit "I4C LengthSummaryTree";
    begin
        JsonTxt := LengthSummaryTree.LoadBreakdownFromPurchase(Rec);
        CurrPage.LengthBreakdownAddIn.SetData(JsonTxt);
    end;
}