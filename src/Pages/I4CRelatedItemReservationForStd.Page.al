page 50124 "I4C RelatedItem Reserve Std"
{
    Caption = 'Related Item Reservation';
    SourceTable = "Sales Line";
    ApplicationArea = All;
    UsageCategory = Administration;
    Editable = false;
    PageType = List;

    layout
    {
        area(content)
        {
            group(DemandGroup)
            {

                Caption = 'Demands';

                field(ItemNo; Rec."No.")
                {
                    ApplicationArea = Reservation;
                    Caption = 'Item';

                }
                field("Shipment Date"; Rec."Shipment Date")
                {
                    ApplicationArea = Reservation;
                    Caption = 'Shipment Date';
                }
                field("Unit of Measure"; Rec.GetItem()."Base Unit of Measure")
                {
                    ApplicationArea = Reservation;
                    Caption = 'Base Unit of Measure';
                }

                field("Reserved Quantity"; Rec."Reserved Qty. (Base)")
                {
                    ApplicationArea = Reservation;
                    Visible = true;
                }

                field("Unreserved Quantity"; Rec."Quantity (Base)" - Rec."Reserved Qty. (Base)")
                {
                    ApplicationArea = Reservation;
                    Visible = true;
                }
            }
            group(RelatedItems_RelatedItemInventoryGroup)
            {
                ShowCaption = false;
                group(RelatedItemsGroup)
                {
                    Caption = 'Related Items';
                    part(RelatedItems; "I4C Related Items")
                    {
                        ApplicationArea = All;
                        UpdatePropagation = Both;
                        SubPageLink = "Item No." = FIELD("No.");
                    }
                }

                group(RelatedItemInventoryGroup)
                {
                    Caption = 'Related Item Inventory';
                    part(RelatedItem_Inventory; "I4C Supply")
                    {
                        Provider = RelatedItems;
                        UpdatePropagation = SubPart;

                        SubPageLink = "Item No." = FIELD("Related Item No.");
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
            actionref(CancelReserve_prompted; CancelReserve)
            {

            }
            actionref(ItemTrackingLines_prompted; ItemTrackingLines)
            {

            }
            actionref(ReservationEntries_prompted; "Reservation Entries")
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
                    Builder: Codeunit "I4C Len Cutting Buffer Builder";
                    CableParam: Record "I4C Cable Parameters";
                    SupplyRec: Record "I4C Supply";
                    RecRef: RecordRef;

                    NonLenRelCutByProd: Codeunit "I4C NonLen RelItem Cut By Prd";
                begin
                    CreateSessionId();
                    CableParam := CableParam.GetCompanyRecord();

                    CurrPage.RelatedItem_Inventory.Page.GetRecord(SupplyRec);

                    RecRef.GetTable(Rec);

                    Builder.BuildForContextForNonLengthRelatedCutting(SessionId, RecRef, SupplyRec);

                    case CableParam."Cutting order creation" of
                        "I4C Cutting order creation"::"Production Orders":
                            begin
                                NonLenRelCutByProd.ProcessCuttingOrders(SessionId, SupplyRec);
                            end;
                        "I4C Cutting order creation"::"Assembly Orders":
                            begin

                            end;

                    end;

                end;
            }

            action(CancelReserve)
            {
                Enabled = CurrentRecordReserved;
                ApplicationArea = Reservation;
                Caption = 'Cancel Reservation';
                Image = Cancel;
                ToolTip = 'Cancel the reservation for selected length.';
                Scope = Repeater;

                trigger OnAction()
                var
                    ReservEntry: Record "Reservation Entry";
                    ReservEngineMgt: Codeunit "Reservation Engine Mgt.";
                begin
                    ReservEntry.Reset();
                    ReservEntry.SetSourceFilter(
                                        Database::"Sales Line",
                                        Rec."Document Type".AsInteger(),
                                        Rec."Document No.",
                                        Rec."Line No.",
                                        false);

                    ReservEntry.SetRange("Reservation Status", ReservEntry."Reservation Status"::Reservation);

                    if ReservEntry.Find('-') then
                        repeat
                            ReservEngineMgt.CancelReservation(ReservEntry);
                        until ReservEntry.Next() = 0;
                end;
            }

            action("Reservation Entries")
            {
                AccessByPermission = TableData Item = R;
                ApplicationArea = Reservation;
                Caption = 'Reservation Entries';
                Image = ReservationLedger;
                Enabled = Rec.Type = Rec.Type::Item;
                ToolTip = 'View all reservation entries for the selected item. This action is available only for lines that contain an item.';

                trigger OnAction()
                begin
                    Rec.ShowReservationEntries(true);
                end;
            }
            action(ItemTrackingLines)
            {
                ApplicationArea = ItemTracking;
                Caption = 'Item &Tracking Lines';
                Image = ItemTrackingLines;
                ShortCutKey = 'Ctrl+Alt+I';
                Enabled = Rec.Type = Rec.Type::Item;
                ToolTip = 'View or edit serial, lot and package numbers for the selected item. This action is available only for lines that contain an item.';

                trigger OnAction()
                begin
                    Rec.OpenItemTrackingLines();
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        ReservedQty: Decimal;
    begin


        CurrPage.RelatedItem_Inventory.Page.PopulateSupplyListForRelatedItems(Rec."No.", Rec."Location Code", Rec."Shipment Date");
    end;

    trigger OnAfterGetCurrRecord()
    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        RelatedItemRec: Record "I4C Related Items";
    begin
        Rec.CalcFields("Reserved Qty. (Base)");

        if Rec."Quantity (Base)" - Rec."Reserved Qty. (Base)" > 0 then
            currentRecordReserved := false
        else
            currentRecordReserved := true;

        CurrPage.RelatedItems.Page.GetRecord(RelatedItemRec);
        CurrPage.RelatedItem_Inventory.Page.FilterSuppliesForDemand(Rec."Quantity (Base)" - Rec."Reserved Qty. (Base)");
    end;

    local procedure CreateSessionId()
    begin
        if IsNullGuid(SessionId) then
            SessionId := CreateGuid();
    end;

    var
        currentRecordReserved: Boolean;
        SessionId: Guid;
}