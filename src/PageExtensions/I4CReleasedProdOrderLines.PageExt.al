pageextension 50107 "I4C ReleasedProdOrderLines Ext" extends "Released Prod. Order Lines"
{
    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = isLengthItem;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = isLengthItem;
            }
        }

        modify(Quantity)
        {
            Editable = not isLengthItem;
        }
    }
    actions
    {
        addlast(Processing)
        {
            action(I4CViewLengths)
            {
                Caption = 'Lengths';
                ToolTip = 'Opens the form to view or manage length details of selected line.';
                ApplicationArea = All;
                Image = View;
                Enabled = isLengthItem;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.SetRange("Source Type", Database::"Prod. Order Line");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Lengths.FindSet();

                    Page.RunModal(Page::"I4C Length View", Lengths);
                end;
            }

            // action(I4CLengthReservation)
            // {
            //     Caption = 'Length Reservation';
            //     ToolTip = 'Reserves quantity for a selected length item.';
            //     ApplicationArea = All;
            //     Image = ReservationLedger;
            //     Enabled = isLengthItem;

            //     trigger OnAction()
            //     var
            //         Lengths: Record "I4C Lengths";
            //         ReservEntry: Record "Reservation Entry";
            //         First: Boolean;
            //         FilterEntryNos: Text;
            //     begin
            //         Lengths.SetRange("Source Type", Database::"Sales Line");
            //         Lengths.SetRange("Source SystemId", Rec.SystemId);
            //         Lengths.FindSet(true);

            //         PAGE.Run(PAGE::"I4C Length Reservation", Lengths);
            //     end;
            // }

            // action(I4CLenCutting)
            // {
            //     Caption = 'Length Cutting';
            //     ToolTip = 'Process the cutting for selected lengths by posting Reclassification journal.';
            //     Image = LotInfo;
            //     ApplicationArea = All;
            //     Enabled = isLengthItem;
            //     trigger OnAction()
            //     var
            //         Workbench: Page "I4C Len Cutting";
            //     begin
            //         Workbench.SetContext(Database::"Sales Line", Rec.SystemId);
            //         Workbench.RunModal();
            //     end;
            // }

        }

        addafter(Components)
        {
            action(I4CProductionAllocation)
            {
                Caption = 'Load Plan';
                ToolTip = 'Opens the reservation page to allocate inventory to production order components.';
                ApplicationArea = All;
                Image = ItemTracking;
                Enabled = true;

                trigger OnAction()
                begin
                    Page.Run(Page::"I4C Prod Component Allocation", Rec);
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        item: Record Item;
    begin
        if (Rec."Item No." <> xrec."Item No.") then begin
            item.Get(Rec."Item No.");
            isLengthItem := item."I4C Is Length Item";
        end;

    end;

    trigger OnAfterGetCurrRecord()
    var
        item: Record Item;
    begin
        if Rec."Item No." <> '' then begin
            item.Get(Rec."Item No.");

            isLengthItem := item."I4C Is Length Item";
        end
        else begin
            isLengthItem := false;
        end;
    end;

    var
        isLengthItem: Boolean;
}