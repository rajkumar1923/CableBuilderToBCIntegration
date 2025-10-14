page 50130 "I4C Prod Components Reserve"
{
    PageType = List;
    SourceTable = "Prod. Order component";
    ApplicationArea = All;
    Editable = false;
    Caption = 'Length Allocation';

    layout
    {
        area(content)
        {
            grid(TopRow)
            {
                // LEFT: components subpage (user selects and clicks Apply)
                group(ComponentsGroup)
                {
                    Caption = 'Prod. Order Components';

                    repeater(Components)
                    {
                        field("Item No."; Rec."Item No.")
                        {
                            ApplicationArea = All;
                            ToolTip = 'Specifies the item number of the component.';
                        }

                        field("Remaining Qty. (Base)"; Rec."Remaining Qty. (Base)")
                        {
                            ApplicationArea = All;
                            ToolTip = 'Specifies the remaining quantity of the component.';
                        }

                        field("Reserved Qty. (Base)"; Rec."Reserved Qty. (Base)")
                        {
                            ApplicationArea = All;
                            ToolTip = 'Specifies the reserved quantity of the component.';
                        }

                    }
                }


                // RIGHT-ish: lengths subpage (user selects and clicks Apply)
                group(InventoryGroup)
                {
                    ShowCaption = false;
                    part(ReservationEntries; "I4C Prod Comp. Reserve Entries")
                    {
                        Caption = 'Reservation Entries';
                        ApplicationArea = Reservation;
                    }

                    part("Inventory"; "I4C Inventory - Length Reserv")
                    {
                        Caption = 'Inventory';
                        // Filter on the sales orders that relate to the customer in the card page.
                        SubPageLink = "Item No." = FIELD("Item No."), "Location Code" = field("Location Code");
                        UpdatePropagation = Both;
                    }
                }
            }


        }
    }
    actions
    {
        area(Promoted)
        {
            actionref(Reserve_prompted; Reserve)
            {

            }

            actionref(CancelReservation_prompted; CancelReservation)
            {

            }
        }

        area(Processing)
        {
            action(Reserve)
            {
                Caption = 'Reserve';
                ToolTip = 'Reserve the selected length.';
                Image = Reserve;
                ApplicationArea = Reservation;
                Enabled = not currentRecordReserved;
                Scope = Repeater;

                trigger OnAction()
                var
                    itemLedgerEntry: Record "Item Ledger Entry";
                    lengthReservation: Codeunit "I4C Length Reservation";
                begin
                    CurrPage.Inventory.Page.SetSelectionFilter(itemLedgerEntry);

                    if itemLedgerEntry.FindSet() then begin
                        repeat
                            lengthReservation.CreateReservationForProdLineComponent(itemLedgerEntry, Rec);
                        until itemLedgerEntry.Next() = 0;
                    end;

                    CurrPage.Update(false);
                end;
            }

            action(CancelReservation)
            {
                AccessByPermission = TableData Item = R;
                ApplicationArea = Reservation;
                Caption = 'Cancel Reservation';
                Image = Cancel;
                ToolTip = 'Cancel the selected reservation entry.';
                Scope = Repeater;
                trigger OnAction()
                var
                    ReservEntry: Record "Reservation Entry";
                    ReservEngineMgt: Codeunit "Reservation Engine Mgt.";
                begin
                    CurrPage.ReservationEntries.Page.SetSelectionFilter(ReservEntry);
                    if ReservEntry.Find('-') then
                        repeat
                            ReservEntry.TestField("Reservation Status", ReservEntry."Reservation Status"::Reservation);
                            ReservEntry.TestField("Disallow Cancellation", false);

                            ReservEngineMgt.CancelReservation(ReservEntry);
                            Commit();
                        until ReservEntry.Next() = 0;
                end;
            }
        }
    }




    trigger OnAfterGetCurrRecord()
    var
        Lengths: Record "I4C Lengths";
    begin
        if (not itemFilterAppliedForInventory) then begin
            CurrPage.Inventory.Page.SetItemFilter(Rec."Item No.");
            itemFilterAppliedForInventory := true;
        end;

        CurrPage.Inventory.Page.SetLengthFilter(0);
        CurrPage.ReservationEntries.Page.SetProdOrderComponent(Rec);
    end;

    var
        itemFilterAppliedForInventory: Boolean;
        currentRecordReserved: Boolean;
        lengthReservation: Codeunit "I4C Length Reservation";
}
