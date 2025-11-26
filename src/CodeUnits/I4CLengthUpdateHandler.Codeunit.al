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
        TransferLine: Record "Transfer Line";
    begin
        TotalLength := LengthRec.GetTotalLengthFromTypeAndSourceSystemId(
                                                        LengthRec."Source Type",
                                                        LengthRec."Source SystemId");

        case LengthRec."Source Type" of
            Database::"Sales Line":
                if SalesLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    if (TotalLength = SalesLine.Quantity) then
                        exit;
                    SalesLine.Validate(Quantity, TotalLength);
                    SalesLine.Modify(true);
                end;

            Database::"Purchase Line":
                if PurchaseLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    if (TotalLength = PurchaseLine.Quantity) then
                        exit;
                    PurchaseLine.Validate(Quantity, TotalLength);
                    PurchaseLine.Modify(true);
                end;
            Database::"Prod. Order Line":
                if ProdOrderLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    if (TotalLength = ProdOrderLine.Quantity) then
                        exit;
                    ProdOrderLine.Validate(Quantity, TotalLength);
                    ProdOrderLine.Modify(true);

                    ProdOrderLine.UpdateProdOrderComp(ProdOrderLine."Qty. per Unit of Measure");
                end;
            Database::"Assembly Header":
                if AsmHeader.GetBySystemId(LengthRec."Source SystemId") then begin
                    if (TotalLength = AsmHeader.Quantity) then
                        exit;
                    AsmHeader.Validate(Quantity, TotalLength);
                    AsmHeader.Modify(true);
                end;
            Database::"Transfer Line":
                if TransferLine.GetBySystemId(LengthRec."Source SystemId") then begin
                    if (TotalLength = TransferLine.Quantity) then
                        exit;
                    TransferLine.Validate(Quantity, TotalLength);
                    TransferLine.Modify(true);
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

        if LengthRec.FindLastReservEntryWithLotNo(ReservEntry, LengthRec."Lot No.") then begin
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

    procedure getDemandType(Var Length: Record "I4C Lengths"): Integer
    var
        ReservEntry: Record "Reservation Entry";
        RelatedReservEntry: Record "Reservation Entry";
    begin

        ReservEntry.SetRange("Lot No.", Length."Lot No.");
        ReservEntry.SetRange("Source Type", Length."Source Type");
        ReservEntry.SetRange("Source ID", Length."Source ID");
        ReservEntry.SetRange("Reservation Status", ReservEntry."Reservation Status"::Reservation);

        if ReservEntry.FindFirst() then begin
            RelatedReservEntry.Get(ReservEntry."Entry No.", false);
            exit(RelatedReservEntry."Source Type");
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
            ReservEntry.Modify(true);
        end;
    end;

    local procedure ValidateAndBreakReservation(var Length: Record "I4C Lengths")
    var
        AsmHeader: Record "Assembly Header";
        ProdOrderLine: Record "Prod. Order Line";
    begin
        case Length."Source Type" of
            Database::"Assembly Header":
                if AsmHeader.GetBySystemId(Length."Source SystemId") then begin
                    ValidateAndBreakReservationForAssemblyLength(Length, AsmHeader);
                end;
            Database::"Prod. Order Line":
                if ProdOrderLine.GetBySystemId(Length."Source SystemId") then begin
                    ValidateAndBreakReservationForProdOrderLineLength(Length, ProdOrderLine);
                end;
        end;
    end;

    local procedure ValidateAndBreakReservationForAssemblyLength(var AsmHeaderLength: Record "I4C Lengths"; AsmHeader: Record "Assembly Header")
    var
        SourceLength: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        SourceLength.Reset();
        SourceLength.SetRange("Lot No.", AsmHeaderLength."Lot No.");
        SourceLength.SetRange("Source Type", getDemandType(AsmHeaderLength));

        if SourceLength.FindSet() then begin

            if not CheckTolerance(SourceLength, AsmHeaderLength) then begin
                LengthReservation.CancelReservation(SourceLength);
            end;
        end;
    end;

    local procedure ValidateAndBreakReservationForProdOrderLineLength(var ProdOrderLineLength: Record "I4C Lengths"; ProdOrderLine: Record "Prod. Order Line")
    var
        SourceLength: Record "I4C Lengths";
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        SourceLength.Reset();
        SourceLength.SetRange("Lot No.", ProdOrderLineLength."Lot No.");
        SourceLength.SetRange("Source Type", getDemandType(ProdOrderLineLength));

        if SourceLength.FindSet() then begin

            if not CheckTolerance(SourceLength, ProdOrderLineLength) then begin
                LengthReservation.CancelReservation(SourceLength);
            end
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

    [EventSubscriber(ObjectType::Table, Database::"I4C Lengths", 'OnAfterDeleteEvent', '', true, true)]
    local procedure OnAfterDelete(var Rec: Record "I4C Lengths"; RunTrigger: Boolean)
    var
        DemandLength : Record "I4C Lengths";
        SupplyCopy: Record "I4C Lengths";
    begin
        if Rec.IsTemporary() or not RunTrigger then
            exit;
        
        SupplyCopy := Rec;

        // Simulate the supply after deletion (qty = 0). Rec still has old qty, so we use a copy with Length Actual = 0
        // for correct reservation validation in ValidateAndBreakReservationForDemand() when there is link between supply and demand .

        SupplyCopy."Length Actual" := 0;

        ValidateAndBreakReservationForDemand(SupplyCopy, DemandLength);
        
        DeleteReservEntry(Rec);

        updateQuantityForParent(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"I4C Lengths", 'OnAfterModifyEvent', '', true, true)]
    local procedure OnAfterModify(var Rec: Record "I4C Lengths"; var xRec: Record "I4C Lengths"; RunTrigger: Boolean)
    var
        DemandLength: Record "I4C Lengths";
        IsReservationBroken: Boolean;
    begin
        if Rec.IsTemporary() or not RunTrigger then
            exit;

        IsReservationBroken := ValidateAndBreakReservationForDemand(Rec, DemandLength);

        ModifyReservEntry(Rec);

        updateQuantityForParent(Rec);

        if IsReservationBroken then
            ReserveFromSupplyLength(Rec, DemandLength);
    end;

    procedure ValidateAndBreakReservationForDemand(
        SupplyLength: Record "I4C Lengths";
        var DemandLength:Record "I4C Lengths"): Boolean
    var
        SupplyDemandValidator: Codeunit "I4C Supply-Demand Validator";
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        if SupplyLength.IsIssue() then
            exit;

        if SupplyDemandValidator.ValidateSupplyAgainstDemand(SupplyLength, DemandLength) then
        begin
            LengthReservation.CancelReservation(DemandLength);
            exit(true);
        end;

        exit(false);
    end;

    procedure ReserveFromSupplyLength(
        SupplyLength: Record "I4C Lengths";
        var DemandLength:Record "I4C Lengths" )
    var
        LengthReservation: Codeunit "I4C Length Reservation";
    begin
        if SupplyLength.IsIssue() then
            exit;

        if (DemandLength.IsIssue()) then
            LengthReservation.ReserveFromSupplyLength(SupplyLength, DemandLength);
    end;
    var
        ReservEngMgmt: Codeunit "Reservation Engine Mgt.";
}

