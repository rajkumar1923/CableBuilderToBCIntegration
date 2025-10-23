codeunit 50112 "I4C Length Update Handler"
{
    Subtype = Normal;

    /// <summary>
    /// Call this to recalculate and update Sales/Purchase Line based on total Lengths.
    /// </summary>
    local procedure updateQuantityForParent(var LengthRec: Record "I4C Lengths")
    var
        TotalLength: Decimal;
        SalesLine: Record "Sales Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AsmHeader: Record "Assembly Header";
    begin
        TotalLength := LengthRec.GetTotalLengthFromTypeAndSourceSystemId(
                                                        LengthRec."Source Type",
                                                        LengthRec."Source SystemId");

        case LengthRec."Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    SalesLine.Validate(Quantity, TotalLength);
                    SalesLine.Modify(true);
                end;

            Database::"Purchase Line":
                if PurchaseLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    PurchaseLine.Validate(Quantity, TotalLength);
                    PurchaseLine.Modify(true);
                end;
            Database::"Prod. Order Line":
                if ProdOrderLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    ProdOrderLine.Validate(Quantity, TotalLength);
                    ProdOrderLine.Modify(true);
                end;
            Database::"Assembly Header":
                if AsmHeader.GetBySystemId(LengthRec."Source SystemId") then begin
                    AsmHeader.Validate(Quantity, TotalLength);
                    AsmHeader.Modify(true);
                end;
        end;
    end;

    local procedure updatePostingQuantityForParent(var LengthRec: Record "I4C Lengths")
    var
        TotalLength: Decimal;
        SalesLine: Record "Sales Line";
        PurchaseLine: Record "Purchase Line";
    begin
        TotalLength := LengthRec.GetTotalLengthForPostingFromTypeAndSourceSystemId(
                                                                    LengthRec."Source Type",
                                                                    LengthRec."Source SystemId");

        case LengthRec."Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    SalesLine.Validate("Qty. to Ship", TotalLength);
                    SalesLine.Modify(true);
                end;

            Database::"Purchase Line":
                if PurchaseLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    PurchaseLine.Validate("Qty. to Receive", TotalLength);
                    PurchaseLine.Modify(true);
                end;
        end;
    end;

    local procedure updateInvoiceQuantityForParent(var LengthRec: Record "I4C Lengths")
    var
        TotalLength: Decimal;
        SalesLine: Record "Sales Line";
        PurchaseLine: Record "Purchase Line";
    begin
        TotalLength := LengthRec.GetTotalLengthForPostingFromTypeAndSourceSystemId(
                                                                LengthRec."Source Type",
                                                                LengthRec."Source SystemId");

        case LengthRec."Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    SalesLine.Validate("Qty. to Invoice", TotalLength);
                    SalesLine.Modify(true);
                end;

            Database::"Purchase Line":
                if PurchaseLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    PurchaseLine.Validate("Qty. to Invoice", TotalLength);
                    PurchaseLine.Modify(true);
                end;
        end;
    end;

    local procedure updateReservationEntry(var LengthRec: Record "I4C Lengths")
    var
        reservEntry: Record "Reservation Entry";
        qtyToHandle: Decimal;
    begin
        if LengthRec.Post then
            qtyToHandle := Abs(LengthRec."Length Actual")
        else
            qtyToHandle := 0;

        if LengthRec.FindReservEntry(reservEntry) then begin
            reservEntry.Validate("Qty. to Handle (Base)", qtyToHandle);
            reservEntry.Modify(true);
        end;
    end;

    procedure DeleteReservEntry(var Rec: Record "I4C Lengths")
    var
        ReservEntry: Record "Reservation Entry";
    begin
        if Rec.IsIssue() then
            exit;

        if Rec.FindLastReservEntryWithLotNo(ReservEntry, Rec."Lot No.") then begin
            ReservEngMgmt.CloseReservEntry(ReservEntry, false, false);
        end;
    end;

    procedure ModifyReservEntry(var Rec: Record "I4C Lengths")
    var
        ReservEntry: Record "Reservation Entry";
    begin
        if Rec.IsIssue() then
            exit;

        if Rec.FindLastReservEntryWithLotNo(ReservEntry, Rec."Lot No.") then begin
            ReservEntry.Validate("Quantity (Base)", Rec.GetLengthActualInBaseUnits());
            ReservEntry.Modify();

            ValidateAndBreakReservation(Rec);
        end;
    end;

    local procedure ValidateAndBreakReservation(var Length: Record "I4C Lengths")
    var
        AsmHeader: Record "Assembly Header";
    begin
        case Length."Source Type" of
            Database::"Assembly Header":
                if AsmHeader.GetBySystemId(Length."Source SystemId") then begin
                    ValidateAndBreakReservationForAssemblyLength(Length, AsmHeader);
                end;
        end;
    end;

    local procedure ValidateAndBreakReservationForAssemblyLength(var AsmHeaderLength: Record "I4C Lengths"; AsmHeader: Record "Assembly Header")
    var
        SalesLength: Record "I4C Lengths";
    begin
        SalesLength.Reset();
        SalesLength.SetRange("Lot No.", AsmHeaderLength."Lot No.");
        SalesLength.SetRange("Source Type", Database::"Sales Line");

        if SalesLength.FindSet() then begin

            if not CheckTolerance(SalesLength, AsmHeaderLength) then begin

                BreakReservationForSalesLength(SalesLength);
            end;

        end;
    end;

    local procedure CheckTolerance(var SourceLength: Record "I4C Lengths"; OutputLength: Record "I4C Lengths"): Boolean
    begin
        if (OutputLength."Length Actual" >= SourceLength.GetUnderDeliveryValue())
        and (OutputLength."Length Actual" <= SourceLength.GetOverDeliveryValue()) then begin
            exit(true);
        end;

        exit(false);
    end;

    local procedure BreakReservationForSalesLength(var SalesLength: Record "I4C Lengths")
    var
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        LengthReservation.CancelReservation(SalesLength);
    end;

    [EventSubscriber(ObjectType::Table, Database::"I4C Lengths", 'OnAfterDeleteEvent', '', true, true)]
    local procedure OnAfterDelete(var Rec: Record "I4C Lengths"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() or not RunTrigger then
            exit;

        DeleteReservEntry(Rec);

        updateQuantityForParent(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"I4C Lengths", 'OnAfterModifyEvent', '', true, true)]
    local procedure OnAfterModify(var Rec: Record "I4C Lengths"; var xRec: Record "I4C Lengths"; RunTrigger: Boolean)
    begin
        if Rec.IsTemporary() or not RunTrigger then
            exit;

        ModifyReservEntry(Rec);

        updateQuantityForParent(Rec);
    end;

    var
        ReservEngMgmt: Codeunit "Reservation Engine Mgt.";
}

