page 50121 "I4C RelatedItem Reserve Len"
{
    Caption = 'Related Item Reservation';
    SourceTable = "I4C Lengths";
    ApplicationArea = All;
    UsageCategory = Administration;
    Editable = false;
    PageType = List;

    layout
    {
        area(content)
        {
            group(LengthGroup)
            {
                Caption = 'Demands';

                repeater(DemandGroup)
                {
                    field("Length (Base)"; Rec.GetLengthActualInBaseUnits())
                    {
                        ApplicationArea = Reservation;
                        Caption = 'Length (Base)';
                        ToolTip = 'Specifies the length in item base unit of measure';
                        DecimalPlaces = 0 : 5;
                    }

                    field("Length"; Rec."Length Actual")
                    {
                        ApplicationArea = Reservation;
                        Visible = false;
                        DecimalPlaces = 0 : 5;
                    }

                    field("Lot No."; Rec."Lot No.")
                    {
                        ApplicationArea = Reservation;
                    }

                    field("Status Issue"; Rec."Status Issue")
                    {
                        Caption = 'Status';
                        ApplicationArea = Reservation;
                        StyleExpr = StatusStyle;
                    }

                    field("Is Cutting Required"; Rec."Is Cutting Required")
                    {
                        ApplicationArea = Reservation;
                    }


                    field("Location Code"; Rec.GetLocationCode())
                    {
                        ApplicationArea = Reservation;
                        Visible = false;
                    }

                    field("Under Delivery Value"; Rec.GetUnderDeliveryValue())
                    {
                        Caption = 'Under Delivery Value';
                        ApplicationArea = Reservation;
                        Visible = false;
                        DecimalPlaces = 0 : 5;
                    }

                    field("Under Delivery Value(Base)"; Rec.GetUnderDeliveryValueInBaseUnits())
                    {
                        Caption = 'Under Delivery Value(Base)';
                        ToolTip = 'Specifies the under delivery value in item base unit of measure';
                        ApplicationArea = Reservation;
                        DecimalPlaces = 0 : 5;
                    }

                    field("Over Delivery Value"; Rec.GetOverDeliveryValue())
                    {
                        Caption = 'Over Delivery Value';
                        ApplicationArea = Reservation;
                        Visible = false;
                        DecimalPlaces = 0 : 5;
                    }

                    field("Over Delivery Value(Base)"; Rec.GetOverDeliveryValueInBaseUnits())
                    {
                        Caption = 'Over Delivery Value(Base)';
                        ToolTip = 'Specifies the over delivery value in item base unit of measure';
                        ApplicationArea = Reservation;
                        DecimalPlaces = 0 : 5;
                    }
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
                        SubPageLink = "Item No." = FIELD("Item No.");
                    }
                }

                group(RelatedItemInventoryGroup)
                {
                    Caption = 'Related Item Inventory';
                    part(RelatedItem_Inventory; "I4C Supply")
                    {
                        Provider = RelatedItems;
                        UpdatePropagation = Both;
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
                    Lengths: Record "I4C Lengths";
                    SupplyRec: Record "I4C Supply";
                    Builder: Codeunit "I4C Len Cutting Buffer Builder";
                    CableParam: Record "I4C Cable Parameters";
                    RelCuttingUsingProd: Codeunit "I4C Rel-Item Cutting Using Prd";
                    RelCuttingUsingAssembly: Codeunit "I4C Rel-Item Cutting Using Asm";
                begin
                    CreateSessionId();
                    CableParam := CableParam.GetCompanyRecord();

                    CurrPage.SetSelectionFilter(Lengths);
                    CurrPage.RelatedItem_Inventory.Page.GetRecord(SupplyRec);

                    if Lengths.FindSet(true) then begin
                        Builder.BuildForContextForRelatedCutting(SessionId, Lengths, SupplyRec);

                        case
                            CableParam."Cutting order creation" of
                            "I4C Cutting order creation"::"Production Orders":
                                begin
                                    RelCuttingUsingProd.ProcessCuttingOrders(SessionId, SupplyRec);
                                end;
                            "I4C Cutting order creation"::"Assembly Orders":
                                begin
                                    RelCuttingUsingAssembly.ProcessCuttingOrders(SessionId, SupplyRec);
                                end;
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
                    lengths: Record "I4C Lengths";
                    LengthReservation: Codeunit "I4C Length Reservation";
                begin
                    CurrPage.SetSelectionFilter(lengths);

                    if lengths.FindSet(true) then
                        repeat
                            LengthReservation.CancelReservation(lengths, true);
                        until lengths.Next() = 0;

                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        RelatedItemRec: Record "I4C Related Items";
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
    begin
        case Rec."Source Type" of
            Database::"Sales Line":
                if SalesLine."Document No." = '' then begin
                    if SalesLine.GetBySystemId(Rec."Source SystemId") then begin
                        ShipmentDate := SalesLine."Shipment Date";
                    end;
                end;
            Database::"Transfer Line":
                if TransferLine."Document No." = '' then begin
                    if TransferLine.GetBySystemId(Rec."Source SystemId") then begin
                        ShipmentDate := TransferLine."Shipment Date";
                    end;
                end;
        end;

        CurrPage.RelatedItem_Inventory.Page.PopulateSupplyListForRelatedItems(Rec."Item No.", Rec.GetLocationCode(), ShipmentDate);
    end;

    trigger OnAfterGetRecord()
    var
        RelatedItemRec: Record "I4C Related Items";
    begin
        statusStyle := Rec.GetIssueStatusStyleText();
        currentRecordReserved := (Rec."Status Issue" = (Rec."Status Issue"::ReservedOrdered)) or
                                 (Rec."Status Issue" = (Rec."Status Issue"::ReservedPhysical));
    end;

    trigger OnAfterGetCurrRecord()
    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        RelatedItemRec: Record "I4C Related Items";
    begin
        CurrPage.RelatedItems.Page.GetRecord(RelatedItemRec);
        CurrPage.RelatedItem_Inventory.Page.FilterSuppliesForDemand(Rec.GetUnderDeliveryValueInBaseUnits());
    end;

    local procedure CreateSessionId()
    begin
        if IsNullGuid(SessionId) then
            SessionId := CreateGuid();
    end;

    var
        statusStyle: Text;
        currentRecordReserved: Boolean;
        isLengthItem: Boolean;
        SessionId: Guid;
        ShipmentDate: Date;
}