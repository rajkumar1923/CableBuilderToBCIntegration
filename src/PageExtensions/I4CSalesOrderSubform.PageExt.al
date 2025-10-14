pageextension 50111 "I4C SalesOrderSubForm Ext" extends "Sales Order Subform"
{
    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }
        }

        modify(Quantity)
        {
            Editable = not IsLengthItem;
        }

        modify("Qty. to Ship")
        {
            Editable = not IsLengthItem;

            trigger OnAssistEdit()
            var
                IsHandled: Boolean;
                TempLengths: Record "I4C Lengths" temporary;
                Lengths: Record "I4C Lengths";
                TotalToShip: Decimal;
                ActionResult: Action;
            begin
                IsHandled := false;

                // Allow other extensions to override this AssistEdit
                OnBeforeQtyToShipAssistEdit(Rec, xRec, IsHandled);
                if IsHandled then
                    exit;

                if IsLengthItem then begin
                    Lengths.SetRange("Source Type", Database::"Sales Line");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Lengths.SetFilter("Status Issue", '<>%1', "I4C Length Status Issue"::Shipped);

                    TempLengths.DeleteAll();
                    if Lengths.FindSet() then
                        repeat
                            TempLengths.Init();
                            TempLengths.TransferFields(Lengths);
                            TempLengths.Insert();
                        until Lengths.Next() = 0;

                    ActionResult := Page.RunModal(Page::"I4C Select Lengths", TempLengths);

                    //ActionResult := SelectPage.RunModal();
                    if ActionResult = Action::LookupOK then begin
                        TotalToShip := 0;
                        if TempLengths.FindSet() then
                            repeat
                                if Lengths.Get(TempLengths."Entry No.") then begin
                                    Lengths."Post" := TempLengths."Post";
                                    Lengths.Modify(false);
                                    if Lengths.Post then
                                        TotalToShip += Lengths."Length Actual";
                                end
                            until TempLengths.Next() = 0;
                        Rec.Validate("Qty. to Ship", TotalToShip);
                        CurrPage.Update();
                    end;

                    OnAfterQtyToShipAssistEdit(Rec, xRec);
                end;
            end;
        }

        modify("Qty. to Invoice")
        {
            Editable = not IsLengthItem;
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
                Enabled = IsLengthItem;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.SetRange("Source Type", Database::"Sales Line");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Lengths.FindSet();

                    Page.RunModal(Page::"I4C Length View", Lengths);
                end;
            }

            action(I4CLengthReservation)
            {
                Caption = 'Length Reservation';
                ToolTip = 'Reserves quantity for a selected length item.';
                ApplicationArea = All;
                Image = ReservationLedger;
                Enabled = IsLengthItem;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                    ReservEntry: Record "Reservation Entry";
                    First: Boolean;
                    FilterEntryNos: Text;
                begin
                    Lengths.SetRange("Source Type", Database::"Sales Line");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);
                    Lengths.SetFilter("Status Issue", '<>%1', "I4C Length Status Issue"::Shipped);
                    Lengths.FindSet(true);

                    PAGE.Run(PAGE::"I4C Length Reservation", Lengths);
                end;
            }

            action(I4CLenCutting)
            {
                Caption = 'Length Cutting';
                ToolTip = 'Process the cutting for selected lengths by posting Reclassification journal.';
                Image = LotInfo;
                ApplicationArea = All;
                Enabled = IsLengthItem;
                trigger OnAction()
                var
                    Workbench: Page "I4C Len Cutting";
                begin
                    Workbench.SetContext(Database::"Sales Line", Rec.SystemId);
                    Workbench.RunModal();
                end;
            }

        }
    }


    [IntegrationEvent(false, false)]
    local procedure OnBeforeQtyToShipAssistEdit(var SalesLine: Record "Sales Line"; xSalesLine: Record "Sales Line"; var IsHandled: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterQtyToShipAssistEdit(var SalesLine: Record "Sales Line"; xSalesLine: Record "Sales Line")
    begin
    end;

    trigger OnModifyRecord(): Boolean
    var
        item: Record Item;
    begin
        if (Rec."No." <> xrec."No.") then begin
            item.Get(Rec."No.");
            IsLengthItem := item."I4C Is Length Item";
        end;

    end;

    trigger OnAfterGetCurrRecord()
    var
        item: Record Item;
    begin
        if Rec."No." <> '' then begin
            item.Get(Rec."No.");

            IsLengthItem := item."I4C Is Length Item";
        end
        else begin
            IsLengthItem := false;
        end;
    end;

    var
        IsLengthItem: Boolean;
}