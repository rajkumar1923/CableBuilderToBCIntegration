page 50133 "I4C Lengths for Allocation Sub"
{
    PageType = ListPart;
    SourceTable = "I4C Lengths";
    ApplicationArea = All;
    Caption = 'Lengths';

    layout
    {
        area(content)
        {
            repeater(Lengths)
            {
                field("Lot No."; Rec."Lot No.") { ApplicationArea = All; }
                field("Length (Base)"; Rec."Length Actual") { ApplicationArea = All; } // use your base field

                // field("Needed Qty (Base)"; NeededQtyBase)
                // {
                //     ApplicationArea = All;
                //     Editable = false;
                //     ToolTip = 'Proportional component qty required for this length.';
                // }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        // recompute for the current row
    end;

    procedure GetSelectedLengthEntryNo(): Integer
    begin
        exit(Rec."Entry No.");
    end;

    procedure getSelectedLengths(
        var SelectedLengths: Record "I4C Lengths"
    )
    begin
        CurrPage.SetSelectionFilter(SelectedLengths);
        SelectedLengths.FindSet();
    end;

    local procedure FilterToCurrentLine()
    var
        POLine: Record "Prod. Order Line";
    begin
        if not POLine.Get(ProdOrderNo, ProdOrderLineNo) then
            exit;

        // Your lengths link by Source SystemId to the Prod. Order Line
        Rec.Reset();
        Rec.SetRange("Source Type", Database::"Prod. Order Line");
        Rec.SetRange("Source SystemId", POLine.SystemId);
    end;



    var
        ProdOrderNo: Code[20];
        ProdOrderLineNo: Integer;
}
