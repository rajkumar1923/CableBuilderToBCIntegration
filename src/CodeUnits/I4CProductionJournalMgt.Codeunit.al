codeunit 50101 I4CProductionJournalMgt
{
    Subtype = Normal;
    // Caption = 'Subscribers for Prod. Order Mgmt.';

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Production Journal Mgt", 'OnBeforeHandling', '', false, false)]
    local procedure HandleOnBeforeHandling(
       ProdOrder: Record "Production Order";
       ActualLineNo: Integer;
       var IsHandled: Boolean)
    var
        TempLengths: Record "I4C Lengths" temporary;
        Lengths: Record "I4C Lengths";
        ActionResult: Action;
        Item: Record Item;
        prodOrderLine: Record "Prod. Order Line";
    begin
        if prodOrderLine.Get(ProdOrder.Status, ProdOrder."No.", ActualLineNo) then begin
            Item.Get(prodOrderLine."Item No.");

            if Item."I4C Is Length Item" then begin
                Lengths.SetRange("Source Type", Database::"Prod. Order Line");
                Lengths.SetRange("Source SystemId", prodOrderLine.SystemId);
                Lengths.setrange("Status Receipt", Lengths."Status Receipt"::Open);

                Clear(TempLengths);

                if Lengths.FindSet() then
                    repeat
                        TempLengths.Init();
                        TempLengths.TransferFields(Lengths);
                        TempLengths.Insert();
                    until Lengths.Next() = 0;

                ActionResult := Page.RunModal(Page::"I4C Select Lengths", TempLengths);

                //ActionResult := SelectPage.RunModal();
                if ActionResult = Action::LookupOK then begin
                    if TempLengths.FindSet() then
                        repeat
                            if Lengths.Get(TempLengths."Entry No.") then begin
                                Lengths."Post" := TempLengths."Post";
                                if Lengths.Post
                                then begin
                                    if (Lengths."Status Receipt" = Lengths."Status Receipt"::Open)
                                    and (Lengths."Length Actual" <> TempLengths."Length Actual") then begin
                                        Lengths."Length Actual" := TempLengths."Length Actual";
                                        Lengths."Length In order Unit" := TempLengths."Length In order Unit";
                                    end;

                                    if (Lengths."Is Start Length" <> TempLengths."Is Start Length") then
                                        Lengths."Is Start Length" := TempLengths."Is Start Length";
                                end;
                                Lengths.Modify(true);
                            end
                        until TempLengths.Next() = 0;
                end
                else if ActionResult = Action::LookupCancel then begin
                    IsHandled := true;
                end;

            end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Production Journal Mgt", 'OnInsertOutputItemJnlLineOnAfterAssignTimes', '', false, false)]
    local procedure OnInsertOutputItemJnlLineOnAfterAssignTimes(var ItemJournalLine: Record "Item Journal Line"; ProdOrderLine: Record "Prod. Order Line"; ProdOrderRoutingLine: Record "Prod. Order Routing Line"; var QtyToPost: Decimal)
    var
        Item: Record Item;
        Lengths: Record "I4C Lengths";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
    begin
        Item.Get(prodOrderLine."Item No.");

        if not Item."I4C Is Length Item" then
            exit;

        if ProdOrderRoutingLine."Prod. Order No." <> '' then begin
            QtyToPost := ProdOrderLine."Remaining Quantity";
            QtyToPost :=
                    MfgCostCalcMgt.CalcQtyAdjdForRoutingScrap(
                        ProdOrderLine.I4CCalcBaseQty(Lengths.GetTotalOpenQtyForPostingFromTypeAndSystemId(Database::"Prod. Order Line", ProdOrderLine.SystemId), 'Length Actual', 'Length Actual(Base)'),
                        ProdOrderRoutingLine."Scrap Factor % (Accumulated)",
                        0);

            QtyToPost += getCountOfStatLengthsForPosting(ProdOrderLine) * ProdOrderRoutingLine."Fixed Scrap Qty. (Accum.)";

            QtyToPost := QtyToPost / ProdOrderLine."Qty. per Unit of Measure";
        end
        else
            QtyToPost := Lengths.GetTotalOpenQtyForPostingFromTypeAndSystemId(Database::"Prod. Order Line", ProdOrderLine.SystemId);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Production Journal Mgt", 'OnInsertConsumptionItemJnlLineOnAfterCopyItemTracking', '', false, false)]
    local procedure OnInsertConsumptionItemJnlLineOnAfterCopyItemTracking(var ItemJournalLine: Record "Item Journal Line"; ItemTrackingCode: Code[10]; var NextLineNo: Integer)
    var
        ReservEntry: Record "Reservation Entry";
        TempReservEntry: Record "Reservation Entry" temporary;
        ReservEntry1: Record "Reservation Entry";
        ReservEntryReceipt: Record "Reservation Entry";
        ProdOrderComponent: Record "Prod. Order Component";
        Item: Record Item;
        ParentItem: Record Item;
        ConsumptionQtyBase: Decimal;
        ProdOrderLine: Record "Prod. Order Line";
        Allocation: Record "I4C Prod Components Allocation";
        Lengths: Record "I4C Lengths";
        AllocatedQty: Decimal;
    begin

        prodOrderLine.Get(prodOrderLine.Status::Released, ItemJournalLine."Order No.", ItemJournalLine."Order Line No.");

        ParentItem.Get(prodOrderLine."Item No.");

        if not ParentItem."I4C Is Length Item" then
            exit;

        if ProdOrderComponent.Get(
                          ProdOrderComponent.Status::Released, ItemJournalLine."Order No.", ItemJournalLine."Order Line No.", ItemJournalLine."Prod. Order Comp. Line No.") then begin

            Item.Get(ProdOrderComponent."Item No.");

            if Item."Item Tracking Code" = '' then
                exit;

            Allocation.SetRange("Prod. Order No.", ItemJournalLine."Order No.");
            Allocation.SetRange("Prod. Order Line No.", ItemJournalLine."Order Line No.");
            Allocation.SetRange("Prod. Order Component No.", ItemJournalLine."Prod. Order Comp. Line No.");

            if Allocation.FindSet() then begin

                repeat
                    if Lengths.Get(Allocation."Length Entry No.") then begin
                        if (Lengths.Post)
                        and (Lengths."Status Receipt" = Lengths."Status Receipt"::Open) then
                            AllocatedQty += Lengths.GetQtyNeededInBaseUnits(ProdOrderComponent, Lengths."Is Start Length");
                    end;

                until Allocation.Next() = 0;

                if AllocatedQty > 0 then begin
                    TempReservEntry.Init();

                    TempReservEntry."Item No." := ProdOrderComponent."Item No.";
                    TempReservEntry."Source Type" := Database::"Prod. Order Component";
                    TempReservEntry."Source ID" := Allocation."Prod. Order No.";
                    TempReservEntry."Source Prod. Order Line" := Allocation."Prod. Order Line No.";
                    TempReservEntry."Source Ref. No." := Allocation."Prod. Order Component No.";
                    TempReservEntry."Location Code" := Allocation."Location Code";

                    TempReservEntry."Lot No." := Allocation."Supply Lot No.";
                    TempReservEntry."Quantity (Base)" := -AllocatedQty;
                    TempReservEntry."Qty. to Handle (Base)" := -AllocatedQty;
                    TempReservEntry."Qty. to Invoice (Base)" := -AllocatedQty;

                    TempReservEntry."Reservation Status" := TempReservEntry."Reservation Status"::Prospect;
                    TempReservEntry.SetPointer(ItemJournalLine.RowID1());

                    TempReservEntry.Insert();
                end;

            end;


            if TempReservEntry.FindSet() then begin
                ReservEntry1.Reset();
                repeat
                    ReservEntry1 := TempReservEntry;
                    ReservEntry1."Entry No." := 0;
                    ReservEntry1.Insert();
                until TempReservEntry.Next() = 0;
            end;
        end;
    end;


    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Production Journal Mgt", 'OnInsertConsumptionItemJnlLineOnBeforeValidateQuantity', '', false, false)]
    local procedure OnInsertConsumptionItemJnlLineOnBeforeValidateQuantity(var ItemJnlLine: Record "Item Journal Line"; ProdOrderComp: Record "Prod. Order Component"; NeededQty: Decimal; var IsHandled: Boolean)
    var
        Item: Record Item;
        Lengths: Record "I4C Lengths";
        ProdOrderLine: Record "Prod. Order Line";
        QtyNeeded: Decimal;
        UOMMgt: Codeunit "Unit of Measure Management";
        ProdOrderRtngLine: Record "Prod. Order Routing Line";
    begin
        if (ProdOrderLine.Get(ProdOrderLine.Status::Released, ProdOrderComp."Prod. Order No.", ProdOrderComp."Prod. Order Line No.")) then begin

            Item.Get(ProdOrderLine."Item No.");

            if not Item."I4C Is Length Item" then
                exit;

            QtyNeeded := ProdOrderLine.I4CGetTotalNeededQtyForSelectedLengths(ProdOrderComp);

            if QtyNeeded <> 0 then
                if (Item."Rounding Precision" > 0) then
                    ItemJnlLine.Validate(Quantity, UOMMgt.RoundToItemRndPrecision(QtyNeeded, Item."Rounding Precision"))
                else
                    ItemJnlLine.Validate(Quantity, Round(QtyNeeded, UOMMgt.QtyRndPrecision()));
            IsHandled := true;
        end;
    end;

    procedure getCountOfStatLengthsForPosting(
        var Rec: Record "Prod. Order Line"
    ): Integer
    var
        Lengths: Record "I4C Lengths";
    begin
        Lengths.SetRange("Source Type", Database::"Prod. Order Line");
        Lengths.SetRange("Source SystemId", Rec.SystemId);
        Lengths.SetRange("Is Start Length", true);
        Lengths.SETFILTER("Status Receipt", '<>%1', Lengths."Status Receipt"::Received);
        Lengths.SetRange(Post, true);

        exit(Lengths.Count());
    end;
}
