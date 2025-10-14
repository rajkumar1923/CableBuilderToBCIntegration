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
        if ReservEntry.Get(Rec."Reservation Entry No", not Rec.IsIssue()) then begin
            ReservEngMgmt.CloseReservEntry(ReservEntry, false, false);
        end;
    end;

    procedure ModifyReservEntry(var Rec: Record "I4C Lengths")
    var
        ReservEntry: Record "Reservation Entry";
    begin
        if Rec.IsIssue() then
            exit;

        if ReservEntry.Get(Rec."Reservation Entry No", true) then begin
            ReservEntry.Validate("Quantity (Base)", Rec.GetLengthActualInBaseUnits());
            ReservEntry.Modify();
        end;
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

