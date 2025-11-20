page 50131 "I4C Prod Component Allocation"
{
    PageType = Card;
    SourceTable = "Prod. Order line";
    ApplicationArea = All;
    Caption = 'Component Allocation per Length';

    layout
    {
        area(content)
        {
            group(LengthsPane)
            {
                Caption = 'Output Lengths';
                part(Lengths; "I4C Lengths for Allocation Sub")
                {
                    SubPageLink = "Source Type" = CONST(Database::"Prod. Order Line"), "Source SystemId" = FIELD(SystemId);
                    ApplicationArea = All;
                    // parent passes context on open
                }
            }

            group(AllocationsPane)
            {
                Caption = 'Allocations (Draft/Confirmed)';
                part(Allocations; "I4C Allocations Subpage")
                {
                    Provider = Lengths;
                    SubPageLink = "Length Entry No." = FIELD("Entry No.");
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(processing)
        {
            action(AutoAllocate)
            {
                Caption = 'Auto Allocate (Selected Length)';
                Image = AutoReserve;
                Promoted = true;
                PromotedCategory = Process;
                trigger OnAction()
                var
                    LengthEntryNo: Integer;
                    AllocMgt: Codeunit "I4C Prod. Comp. Allocation Mgt";
                    Lengths: Record "I4C Lengths";
                begin
                    CurrPage.Lengths.Page.SetSelectionFilter(Lengths);

                    LengthEntryNo := CurrPage.Lengths.PAGE.GetSelectedLengthEntryNo();
                    if LengthEntryNo = 0 then
                        Error('Select a length in the top grid.');

                    Lengths.FindSet(true);

                    AllocMgt.ProcessAllocationForProdOrderLine(Rec, Lengths);

                    RefreshChildren();
                end;
            }

            action(ConfirmDrafts)
            {
                Caption = 'Confirm Allocations';
                Image = Approve;
                trigger OnAction()
                var
                    AllocMgt: Codeunit "I4C Prod. Comp. Allocation Mgt";
                begin
                    // AllocMgt.ConfirmAllocationsForComponent(ProdOrderNo, ProdOrderCompNo);
                    // RefreshChildren();
                end;
            }

            action(UnreserveSelected)
            {
                Caption = 'Unreserve Selected';
                Image = Cancel;
                trigger OnAction()
                begin
                    CurrPage.Allocations.PAGE.UnreserveSelected();
                    RefreshChildren();
                end;
            }
        }
    }

    local procedure RefreshChildren()
    begin
        CurrPage.Lengths.Page.Update(false);
        CurrPage.Allocations.Page.Update(false);
    end;
}
