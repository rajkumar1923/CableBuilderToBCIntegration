/// <summary>
/// Page I4C Transfer Lengths Summary factbox (ID 50134).
/// </summary>
page 50141 "I4C TransferLenSummary Factbox"
{
    Caption = 'Length Summary';
    PageType = CardPart;
    SourceTable = "Transfer Line";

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

            cuegroup(LengthDetails)
            {
                ShowCaption = false;

                field(TotalLengths; AllLengths.Count())
                {
                    Caption = 'Total';
                    ApplicationArea = All;
                    Visible = IsLengthItem;
                    ToolTip = 'Total number of cable lengths linked to this Trasnfer order line.';
                    DrillDownPageId = "I4C Length View";

                    trigger OnDrillDown()
                    begin
                        Page.RunModal(Page::"I4C Length View", AllLengths);
                    end;
                }

                field(ReservedPhysicalLengths; ReservedPhysicalLengths.Count())
                {
                    Caption = 'Reserved Physical';
                    ApplicationArea = All;
                    Visible = IsLengthItem;
                    ToolTip = 'Number of lengths physically reserved from available stock.';
                    StyleExpr = 'Favorable';
                    DrillDownPageId = "I4C Length View";

                    trigger OnDrillDown()
                    begin
                        Page.RunModal(Page::"I4C Length View", ReservedPhysicalLengths);
                    end;

                }

                field(ReservedOrderedLengths; ReservedOrderedLengths.Count())
                {
                    Caption = 'Reserved Ordered';
                    ApplicationArea = All;
                    Visible = IsLengthItem;
                    ToolTip = 'Number of lengths not physically reserved from available stock.';
                    StyleExpr = 'Unfavorable';
                    DrillDownPageId = "I4C Length View";

                    trigger OnDrillDown()
                    begin
                        Page.RunModal(Page::"I4C Length View", ReservedOrderedLengths);
                    end;

                }

                field(UnreservedLengths; UnreservedLengths.Count())
                {
                    Caption = 'Open';
                    ApplicationArea = All;
                    Visible = IsLengthItem;
                    ToolTip = 'Number of lengths that are still unreserved and awaiting allocation.';
                    DrillDownPageId = "I4C Length View";

                    trigger OnDrillDown()
                    begin
                        Page.RunModal(Page::"I4C Length View", UnreservedLengths);
                    end;
                }

                field(CuttingLengths; RequiresCuttingLengths.Count())
                {
                    Caption = 'To Cut';
                    ApplicationArea = All;
                    Visible = IsLengthItem;
                    ToolTip = 'Number of lengths that must be cut from stock to fulfill the sales order.';
                    DrillDownPageId = "I4C Length View";

                    trigger OnDrillDown()
                    begin
                        Page.RunModal(Page::"I4C Length View", RequiresCuttingLengths);
                    end;
                }
            }
        }
    }


    trigger OnAfterGetCurrRecord()
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
    begin
        IsLengthItem := false;
        clear(AllLengths);
        clear(ReservedLengths);
        Clear(UnreservedLengths);

        if (Rec."Item No." <> '') then begin
            if Item.get(Rec."Item No.") and Item."I4C Is Length Item" then begin

                IsLengthItem := true;

                AllLengths.SetRange("Source Type", Database::"Transfer Line");
                AllLengths.SetRange("Source SystemId", Rec.SystemId);

                ReservedPhysicalLengths.SetRange("Source Type", Database::"Transfer Line");
                ReservedPhysicalLengths.SetRange("Source SystemId", Rec.SystemId);
                ReservedPhysicalLengths.SetRange("Status Issue", Lengths."Status Issue"::ReservedPhysical);

                ReservedOrderedLengths.SetRange("Source Type", Database::"Transfer Line");
                ReservedOrderedLengths.SetRange("Source SystemId", Rec.SystemId);
                ReservedOrderedLengths.SetRange("Status Issue", Lengths."Status Issue"::ReservedOrdered);


                UnreservedLengths.SetRange("Source Type", Database::"Transfer Line");
                UnreservedLengths.SetRange("Source SystemId", Rec.SystemId);
                UnreservedLengths.SetRange("Status Issue", Lengths."Status Issue"::Open);

                RequiresCuttingLengths.SetRange("Source Type", Database::"Transfer Line");
                RequiresCuttingLengths.SetRange("Source SystemId", Rec.SystemId);
                RequiresCuttingLengths.SetRange("Is Cutting Required", true);
            end;
        end;

        LoadBreakdown();
    end;


    local procedure LoadBreakdown()
    var
        LengthSummaryTree: Codeunit "I4C LengthSummaryTree";
        JsonTxt: Text;
    begin
        JsonTxt := LengthSummaryTree.LoadBreakdownFromTreansfer(Rec);
        CurrPage.LengthBreakdownAddIn.SetData(JsonTxt);
    end;

    var
        AllLengths: Record "I4C Lengths";
        ReservedLengths: Record "I4C Lengths";
        UnreservedLengths: record "I4C Lengths";
        RequiresCuttingLengths: Record "I4C Lengths";
        ReservedPhysicalLengths: Record "I4C Lengths";
        ReservedOrderedLengths: Record "I4C Lengths";
        IsLengthItem: Boolean;
}
