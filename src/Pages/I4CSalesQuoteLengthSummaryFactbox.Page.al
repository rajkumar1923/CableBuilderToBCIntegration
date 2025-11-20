/// <summary>
/// Page I4C Sales Quote Lengths Summary factbox (ID 50134).
/// </summary>
page 50136 "I4C SLSQuoteLenSummary Factbox"
{
    Caption = 'Length Summary';
    PageType = CardPart;
    SourceTable = "Sales Line";

    layout
    {
        area(content)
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
    var
        Lengths: Record "I4C Lengths";
    begin
        LoadBreakdown();
    end;


    local procedure LoadBreakdown()
    var
        LengthSummaryTree: Codeunit "I4C LengthSummaryTree";
        JsonTxt: Text;
    begin
        JsonTxt := LengthSummaryTree.LoadBreakdownFromSales(Rec);
        CurrPage.LengthBreakdownAddIn.SetData(JsonTxt);
    end;

    var
        AllLengths: Record "I4C Lengths";
        ReservedLengths: Record "I4C Lengths";
        UnreservedLengths: record "I4C Lengths";
        RequiresCuttingLengths: Record "I4C Lengths";
        IsLengthItem: Boolean;
}
