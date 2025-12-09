page 50120 "I4C Length Reservation"
{
    PageType = List;
    SourceTable = "I4C Lengths";
    ApplicationArea = Reservation;
    Caption = 'Length Reservation';
    Editable = false;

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

                    field("Under Delivery Value"; Rec.GetUnderDeliveryValue)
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

                    field("Over Delivery Value"; Rec.GetOverDeliveryValue)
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

            group(LedgerGroup)
            {
                Caption = 'Inventory';

                part("Inventory"; "I4C Supply")
                {
                    UpdatePropagation = Both;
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

            actionref(AutoReserve_Promoted; AutoReserve)
            {

            }

            actionref(ProcessCutting_Prompted; ProcessCutting)
            {

            }
            actionref(ProcessCuttingOrder_Prompted; ProcessCuttingOrder)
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
                Enabled = not CurrentRecordReserved;
                Scope = Repeater;

                trigger OnAction()
                var
                    Supply: Record "I4C Supply";
                    LengthReservation: Codeunit "I4C Length Reservation";
                    SelectedLengths: Record "I4C Lengths";
                begin
                    CurrPage.SetSelectionFilter(SelectedLengths);
                    CurrPage.Inventory.Page.GetRecord(Supply);

                    if SelectedLengths.FindSet() then begin
                        repeat
                            if (SelectedLengths."Status Issue" = SelectedLengths."Status Issue"::Open) then begin
                                LengthReservation.ReserveLengthFromSupply(SelectedLengths, Supply);
                                CurrPage.Inventory.Page.RefreshQtyAfterReservation();

                            end;
                        until SelectedLengths.Next() = 0;
                    end;

                    CurrPage.Update(false);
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
                    Lengths: Record "I4C Lengths";
                    DemandReservEntry: Record "Reservation Entry";
                    SupplyReservEntry: Record "Reservation Entry";
                begin
                    CurrPage.SetSelectionFilter(Lengths);

                    if Lengths.FindSet(true) then
                        repeat
                            if Lengths.FindLastReservEntryWithLotNo(DemandReservEntry, Lengths."Lot No.", Lengths.GetLengthActualInBaseUnits()) then
                                SupplyReservEntry.Get(DemandReservEntry."Entry No.", true);

                            LengthReservation.CancelReservation(Lengths, true);
                            CurrPage.Inventory.Page.UpdateSupplyAfterUnreservation(SupplyReservEntry);

                        until Lengths.Next() = 0;

                    CurrPage.Update(false);
                end;
            }

            action(AutoReserve)
            {
                ApplicationArea = Reservation;
                Caption = 'Auto Reserve';
                Image = AutoReserve;
                ToolTip = 'Automatically reserves the selected lengths.';

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    CurrPage.SetSelectionFilter(Lengths);

                    if Lengths.FindSet(true) then
                        repeat

                            LengthReservation.AutoReserveUnassignedLengths(Lengths);

                        until Lengths.Next() = 0;

                    CurrPage.Update(false);
                end;
            }

            action(ProcessCutting)
            {
                ApplicationArea = Reservation;
                Caption = 'Process Cutting(Journal)';
                Image = AutoReserve;
                ToolTip = 'Automatically process the cutting for selected lengths by posting Reclassification journal.';
                Enabled = EnableProcessCutting;

                trigger OnAction()
                var
                    lengths: Record "I4C Lengths";
                    CuttingProcessor: Codeunit "I4C Length Cutting Processor";
                begin
                    CurrPage.SetSelectionFilter(lengths);

                    if lengths.FindSet(true) then
                        CuttingProcessor.ProcessCuttingFromLengths(lengths);

                    CurrPage.Update(false);
                end;
            }

            action(ProcessCuttingOrder)
            {
                ApplicationArea = Reservation;
                Caption = 'Process Cutting(Order)';
                Image = AssemblyOrder;
                Enabled = EnableProcessCutting;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                    CuttingUsingAssembly: Codeunit "I4C Len Cutting Order Process";
                    Builder: Codeunit "I4C Len Cutting Buffer Builder";
                    CableParam: Record "I4C Cable Parameters";
                    CuttingUsingProd: Codeunit "I4C Cutting Using Prod";
                begin
                    CableParam := CableParam.GetCompanyRecord();

                    createSession();
                    CurrPage.SetSelectionFilter(Lengths);
                    if Lengths.FindSet(true) then begin
                        Builder.BuildForContextForSelectedLengths(SessionId, SourceType, SystemId, Lengths);

                        case
                            CableParam."Cutting order creation" of
                            "I4C Cutting order creation"::"Production Orders":
                                begin
                                    CuttingUsingProd.ProcessCuttingOrders(SessionId);
                                end;
                            "I4C Cutting order creation"::"Assembly Orders":
                                begin
                                    CuttingUsingAssembly.ProcessCuttingOrders(SessionId);
                                end;
                        end;
                    end;

                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        ShipmentDate: Date;
    begin
        case Rec."Source Type" of
            Database::"Sales Line":
                if SalesLine."Document No." = '' then begin
                    if SalesLine.GetBySystemId(Rec."Source SystemId") then begin
                        SourceType := Database::"Sales Line";
                        SystemId := SalesLine.SystemId;
                        ShipmentDate := SalesLine."Shipment Date";
                    end;

                end;
            Database::"Transfer Line":
                if TransferLine."Document No." = '' then begin
                    if TransferLine.GetBySystemId(Rec."Source SystemId") then begin
                        SourceType := Database::"Transfer Line";
                        SystemId := TransferLine.SystemId;
                        ShipmentDate := TransferLine."Shipment Date";
                    end;

                end;
        end;

        CurrPage.Inventory.Page.PopulateSupplyList(Rec."Item No.", Rec.GetLocationCode(), ShipmentDate);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        CurrentRecordReserved := Rec."Lot No." <> '';
        EnableProcessCutting := (Rec."Is Cutting Required") and (Rec."Status Issue" <> "I4C Length Status Issue"::ReservedOrdered);

        CurrPage.Inventory.Page.FilterSuppliesForDemand(Rec.GetUnderDeliveryValueInBaseUnits());
    end;

    trigger OnAfterGetRecord()
    begin
        statusStyle := Rec.GetIssueStatusStyleText();
    end;

    local procedure createSession()
    begin
        if IsNullGuid(SessionId) then
            SessionId := CreateGuid();
    end;

    var
        SalesLine: Record "Sales Line";
        TransferLine: Record "Transfer Line";
        CurrentRecordReserved: Boolean;
        LengthReservation: Codeunit "I4C Length Reservation";
        StatusStyle: Text;
        EnableProcessCutting: Boolean;
        SessionId: Guid;
        SystemId: Guid;
        SourceType: Integer;
}
