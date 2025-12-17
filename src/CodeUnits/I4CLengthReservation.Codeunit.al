codeunit 50114 "I4C Length Reservation"
{
    procedure CreateReservationForProdLineComponent(
        var ItemLedgerEntry: Record "Item Ledger Entry";
        var ProdOrderComponent: Record "Prod. Order Component")
    var
        TrackingSpecification: Record "Tracking Specification";
        ReservMgt: Codeunit "Reservation Management";
        ReservEntry: Record "Reservation Entry";
        QtyNeededInBase: Decimal;
        QtyAvailable: Decimal;
        QtyToReserve: Decimal;
    begin
        ProdOrderComponent.CalcFields("Reserved Qty. (Base)");
        QtyNeededInBase := Abs(ProdOrderComponent."Remaining Qty. (Base)") - Abs(ProdOrderComponent."Reserved Qty. (Base)");
        QtyAvailable := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";

        if QtyNeededInBase > QtyAvailable then
            QtyToReserve := QtyAvailable
        else
            QtyToReserve := QtyNeededInBase;

        if QtyToReserve = 0 then
            exit;

        ProdOrderComponent.SetReservationEntry(ReservEntry);

        ReservMgt.SetReservSource(ProdOrderComponent, Enum::"Transfer Direction".FromInteger(ReservEntry."Source Subtype"));
        ReservMgt.SetTrackingFromReservEntry(ReservEntry);

        TrackingSpecification.InitTrackingSpecification(
            DATABASE::"Item Ledger Entry", 0, '', '', 0, ItemLedgerEntry."Entry No.",
            ItemLedgerEntry."Variant Code", ItemLedgerEntry."Location Code", ItemLedgerEntry."Qty. per Unit of Measure");
        TrackingSpecification.CopyTrackingFromItemLedgEntry(ItemLedgerEntry);
        ReservMgt.CreateReservation(
          ReservEntry.Description, 0D, 0, QtyToReserve, TrackingSpecification);
    end;
    // Need to Review again
    procedure CreateReservationForProdLineComponentUsingSupplyRec(
        var SupplyRec: Record "I4C Supply";
        var ProdOrderComponent: Record "Prod. Order Component")
    var
        TrackingSpecification: Record "Tracking Specification";
        ReservMgt: Codeunit "Reservation Management";
        ReservEntry: Record "Reservation Entry";
        QtyNeededInBase: Decimal;
        QtyAvailable: Decimal;
        QtyToReserve: Decimal;
    begin

        ProdOrderComponent.CalcFields("Reserved Qty. (Base)");
        QtyNeededInBase := Abs(ProdOrderComponent."Remaining Qty. (Base)") - Abs(ProdOrderComponent."Reserved Qty. (Base)");
        QtyAvailable := GetQtyAvailableBaseFromSupply(SupplyRec);

        if QtyNeededInBase > QtyAvailable then
            QtyToReserve := QtyAvailable
        else
            QtyToReserve := QtyNeededInBase;

        if QtyToReserve = 0 then
            exit;

        ProdOrderComponent.SetReservationEntry(ReservEntry);

        ReservMgt.SetReservSource(ProdOrderComponent, Enum::"Transfer Direction".FromInteger(ReservEntry."Source Subtype"));
        ReservMgt.SetTrackingFromReservEntry(ReservEntry);

        InitTrackingSpecificationFromSupply(TrackingSpecification, SupplyRec);

        ReservMgt.CreateReservation(
          ReservEntry.Description, 0D, 0, QtyToReserve, TrackingSpecification);
    end;

    procedure ReserveLengthFromSupply(
        var Length: Record "I4C Lengths";
        Supply: Record "I4C Supply")
    var
        TrackingSpecification: Record "Tracking Specification";
        QtyAvailableBase: Decimal;
    begin
        InitTrackingSpecificationFromSupply(TrackingSpecification, Supply);

        QtyAvailableBase := GetQtyAvailableBaseFromSupply(Supply);

        ReserveLengthFromTrackingSpecification(Length, TrackingSpecification, QtyAvailableBase);
    end;

    procedure ReserveLengthFromItemLedgerEntry(
        var Length: Record "I4C Lengths";
        ItemLedgerEntry: Record "Item Ledger Entry")
    var
        TrackingSpecification: Record "Tracking Specification";
    begin
        TrackingSpecification.InitTrackingSpecification(
                Database::"Item Ledger Entry",
                0,
                '',
                '',
                0,
                ItemLedgerEntry."Entry No.",
                ItemLedgerEntry."Variant Code",
                ItemLedgerEntry."Location Code",
                ItemLedgerEntry."Qty. per Unit of Measure");

        TrackingSpecification.CopyTrackingFromItemLedgEntry(ItemLedgerEntry);

        ItemLedgerEntry.CalcFields("Reserved Quantity");

        ReserveLengthFromTrackingSpecification(Length, TrackingSpecification, ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity");
    end;

    procedure ReserveLengthFromAssemblyHeader(
            var Length: Record "I4C Lengths";
            AssemblyHeader: Record "Assembly Header";
            LotNo: Code[50])
    var
        TrackingSpecification: Record "Tracking Specification";
    begin

        TrackingSpecification.InitTrackingSpecification(
          DATABASE::"Assembly Header",
          AssemblyHeader."Document Type".AsInteger(),
          AssemblyHeader."No.",
          '',
          0,
          0,
          AssemblyHeader."Variant Code",
          AssemblyHeader."Location Code",
          AssemblyHeader."Qty. per Unit of Measure");

        TrackingSpecification."Lot No." := LotNo;

        ReserveLengthFromTrackingSpecification(Length, TrackingSpecification, Length.GetLengthActualInBaseUnits());

    end;

    procedure ReserveLengthFromProdOrderLine(
            var Length: Record "I4C Lengths";
            ProdOrderLine: Record "Prod. Order Line";
            LotNo: Code[50])
    var
        TrackingSpecification: Record "Tracking Specification";
    begin

        TrackingSpecification.InitTrackingSpecification(
          DATABASE::"Prod. Order Line",
          ProdOrderLine.Status.AsInteger(),
          ProdOrderLine."Prod. Order No.",
          '',
          ProdOrderLine."Line No.",
          0,
          ProdOrderLine."Variant Code",
          ProdOrderLine."Location Code",
          ProdOrderLine."Qty. per Unit of Measure");

        TrackingSpecification."Lot No." := LotNo;

        ReserveLengthFromTrackingSpecification(Length, TrackingSpecification, Length.GetLengthActualInBaseUnits());

    end;

    procedure InitTrackingSpecificationFromSupply(
        var TrackingSpecification: Record "Tracking Specification";
        Supply: Record "I4C Supply" temporary)
    begin
        TrackingSpecification.InitTrackingSpecification(
            Supply."Source Type",
            Supply."Source Subtype",
            Supply."Source ID",
            Supply."Source Batch Name",
            Supply."Source Prod. Order Line",
            Supply."Source Ref. No.",
            Supply."Variant Code",
            Supply."Location Code",
            Supply."Qty. per UOM");
        if Supply."Lot No." <> '' then
            TrackingSpecification."Lot No." := Supply."Lot No.";
    end;

    procedure InitTrackingSpecificationFromLength(
        var TrackingSpecification: Record "Tracking Specification";
        SupplyLength: Record "I4C Lengths")
    var
        PurchLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
    begin
        TrackingSpecification.InitTrackingSpecification(
            SupplyLength."Source Type",
            SupplyLength."Source Subtype",
            SupplyLength."Source ID",
            SupplyLength."Source Batch Name",
            SupplyLength."Source Prod. Order Line",
            SupplyLength."Source Ref. No.",
            SupplyLength.GetVariantCode(),
            SupplyLength.GetLocationCode(),
            SupplyLength.GetQtyPerUOM());

        TrackingSpecification."Lot No." := SupplyLength."Lot No.";
    end;

    procedure GetQtyAvailableBaseFromSupply(
        Supply: Record "I4C Supply" temporary): Decimal
    var
        ReservEntry: Record "Reservation Entry";
        ItemLedgerEntry: Record "Item Ledger Entry";
        SupplyPopulationMgt: Codeunit "I4C Supply Population Mgt";
        UntrackedQty: Decimal;
        ReservedQty: Decimal;

    begin
        if Supply."Source Type" = Database::"Item Ledger Entry" then begin
            ItemLedgerEntry.Get(Supply."Source Ref. No.");
            ItemLedgerEntry.CalcFields("Reserved Quantity");

            exit(ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity");
        end;

        ReservEntry.I4CFilterSurplusEntries(
            Supply."Source Type",
            Supply."Source Subtype",
            Supply."Source ID",
            Supply."Source Ref. No.",
            false,
            Supply."Source Batch Name",
            Supply."Source Prod. Order Line",
            Supply."Lot No.");

        ReservEntry.CalcSums(ReservEntry."Quantity (Base)");

        if ReservEntry."Quantity (Base)" <> 0 then begin
            exit(ReservEntry."Quantity (Base)");
        end;

        SupplyPopulationMgt.CalcLineUntrackAndReservedQty(
            Supply."Source Type",
            Supply."Source Subtype",
            Supply."Source ID",
            Supply."Source Ref. No.",
            Supply."Source Batch Name",
            Supply."Source Prod. Order Line",
            Supply."Lot No.",
            Supply."Remaining Quantity",
            UntrackedQty,
            ReservedQty
        );

        exit(UntrackedQty - ReservedQty);
    end;

    procedure GetQtyAvailableBaseFromLength(
        SupplyLength: Record "I4C Lengths"): Decimal
    var
        ReservEntry: Record "Reservation Entry";
        ItemLedgerEntry: Record "Item Ledger Entry";
    begin
        ReservEntry.I4CFilterSurplusEntries(
            SupplyLength."Source Type",
            SupplyLength."Source Subtype",
            SupplyLength."Source ID",
            SupplyLength."Source Ref. No.",
            false,
            SupplyLength."Source Batch Name",
            SupplyLength."Source Prod. Order Line",
            SupplyLength."Lot No.");

        ReservEntry.CalcSums(ReservEntry."Quantity (Base)");

        exit(ReservEntry."Quantity (Base)");
    end;

    procedure MergeReserveEntriesForSameLot(
        SupplyReservEntry: Record "Reservation Entry")
    var
        SurplusReservEntry: Record "Reservation Entry";
        BaseEntry: Record "Reservation Entry";
        TotalQty: Decimal;
        NoOfSurplusReserveEntries: Integer;
    begin
        SurplusReservEntry.I4CFilterSurplusEntries(
            SupplyReservEntry."Source Type",
            SupplyReservEntry."Source Subtype",
            SupplyReservEntry."Source ID",
            SupplyReservEntry."Source Ref. No.",
            false,
            SupplyReservEntry."Source Batch Name",
            SupplyReservEntry."Source Prod. Order Line",
            SupplyReservEntry."Lot No.");

        NoOfSurplusReserveEntries := SurplusReservEntry.Count();

        if NoOfSurplusReserveEntries > 1 then begin
            if SurplusReservEntry.FindSet() then begin
                BaseEntry.TransferFields(SurplusReservEntry);
                BaseEntry."Entry No." := 0;
                TotalQty += SurplusReservEntry."Quantity (Base)";
                SurplusReservEntry.Delete();

                if SurplusReservEntry.Next() <> 0 then begin
                    repeat
                        TotalQty += SurplusReservEntry."Quantity (Base)";
                        SurplusReservEntry.Delete();
                    until SurplusReservEntry.Next() = 0;
                end;

                BaseEntry.Validate("Quantity (Base)", TotalQty);
                BaseEntry.Insert(true);
            end;

        end;
    end;

    procedure ReserveFromSupplyLength(
        SupplyLength: Record "I4C Lengths";
        var SourceLength: Record "I4C Lengths")
    var
        TrackingSpecification: Record "Tracking Specification";
        QtyAvailableBase: Decimal;
    begin
        InitTrackingSpecificationFromLength(TrackingSpecification, SupplyLength);

        QtyAvailableBase := GetQtyAvailableBaseFromLength(SupplyLength);

        ReserveLengthFromTrackingSpecification(SourceLength, TrackingSpecification, QtyAvailableBase);
    end;

    procedure ReserveLengthFromTrackingSpecification(
        var Length: Record "I4C Lengths";
        var TrackingSpecification: Record "Tracking Specification";
        QtyAvailableBase: Decimal)
    var
        ReservEntry: Record "Reservation Entry";
        QtyToReserveBase: Decimal;
    begin
        Length.SetReservationEntry(ReservEntry);

        QtyToReserveBase := CalculateQuantityToAssign(Length, ReservEntry, QtyAvailableBase);

        if QtyToReserveBase = 0 then
            exit;

        clear(ReservMgt);

        BuildReservationEntryFromTrackingSpecifications(ReservEntry, TrackingSpecification);

        ReservMgt.SetReservSource(Length.GetSource(), Enum::"Transfer Direction".FromInteger(ReservEntry."Source Subtype"));
        ReservMgt.SetTrackingFromReservEntry(ReservEntry);
        ReservMgt.CreateReservation(
          ReservEntry.Description, 0D, 0, QtyToReserveBase, TrackingSpecification);

        UpdateLengthWithReservation(Length, TrackingSpecification."Lot No.", TrackingSpecification."Source Type");

        if Length."Source Type" = Database::"Transfer Line" then begin
            SynchronizeLinkedSources(Length, '');
        end;
    end;

    local procedure CalculateQuantityToAssign(
        var Length: Record "I4C Lengths";
        var ReservEntry: Record "Reservation Entry";
        var AvailableQtyBase: Decimal): Decimal;
    var
        UnitOfMeasureManagement: Codeunit "Unit of Measure Management";
    begin
        if (AvailableQtyBase = Length.GetLengthActualInBaseUnits()) or
           (AvailableQtyBase > Length.GetOverDeliveryValueInBaseUnits()) then
            exit(Length.GetLengthActualInBaseUnits())

        else if (AvailableQtyBase >= Length.GetUnderDeliveryValueInBaseUnits()) then
            exit(AvailableQtyBase)
        else
            exit(0);
    end;

    local procedure BuildReservationEntryFromTrackingSpecifications(var ReservEntry: Record "Reservation Entry"; var TrackingSpecification: Record "Tracking Specification")
    begin
        ReservEntry."Lot No." := TrackingSpecification."Lot No.";
        ReservEntry."Serial No." := TrackingSpecification."Serial No.";
        ReservEntry."Location Code" := TrackingSpecification."Location Code";
    end;

    local procedure UpdateLengthWithReservation(
        var Length: Record "I4C Lengths";
        LotNo: Code[50];
        SourceType: Integer)
    var
        ReservEntry: Record "Reservation Entry";
    begin
        Length.FindLastReservEntryWithLotNo(ReservEntry, LotNo);

        Length."Lot No." := LotNo;
        Length.Validate("Length Actual", abs(ReservEntry.Quantity));
        Length."Reservation Entry No" := ReservEntry."Entry No.";
        Length."Status Issue" := GetStatusIssue(SourceType);
        Length."Is Cutting Required" := Length.IsCuttingRequired();

        Length.Modify(true);
    end;

    local procedure GetStatusIssue(SourceType: Integer): Enum "I4C Length Status Issue"
    begin
        case SourceType of
            Database::"Prod. Order Line",
            Database::"Purchase Line",
            Database::"Assembly Header":
                exit("I4C Length Status Issue"::ReservedOrdered);
        end;

        exit("I4C Length Status Issue"::ReservedPhysical);
    end;

    procedure SynchronizeLinkedSources(
        var Length: Record "I4C Lengths";
        LotNo: Code[50]): Boolean
    var
        ReservEntry: Record "Reservation Entry";
        ItemTrackingMgt: Codeunit "Item Tracking Management";
        CurrentSourceRowID: Text[250];
        SecondSourceRowID: Text[250];
    begin
        Length.FindLastReservEntryWithLotNo(ReservEntry, LotNo);

        CurrentSourceRowID :=
          ItemTrackingMgt.ComposeRowID(ReservEntry."Source Type",
            0, ReservEntry."Source ID", ReservEntry."Source Batch Name",
            ReservEntry."Source Prod. Order Line", ReservEntry."Source Ref. No.");
        SecondSourceRowID :=
          ItemTrackingMgt.ComposeRowID(ReservEntry."Source Type",
            1, ReservEntry."Source ID", ReservEntry."Source Batch Name",
            ReservEntry."Source Prod. Order Line", ReservEntry."Source Ref. No.");
        if CurrentSourceRowID = '' then
            exit(false);
        if SecondSourceRowID = '' then
            exit(false);

        ItemTrackingMgt.SynchronizeItemTracking(CurrentSourceRowID, SecondSourceRowID, '');
        exit(true);
    end;

    procedure CancelReservation(
        var Length: Record "I4C Lengths"; ShouldDeleteSupply: Boolean)
    var
        SupplyLength: Record "I4C Lengths";
        OrigLength: Record "I4C Lengths";
        OrigDemandReservEntry: Record "Reservation Entry";
        DemandReservEntry: Record "Reservation Entry";
        SupplyReservEntry: Record "Reservation Entry";
    begin
        if Length.FindLastReservEntryWithLotNo(OrigDemandReservEntry, Length."Lot No.", Length.GetLengthActualInBaseUnits()) then begin
            OrigLength := Length;
            SupplyLength := GetSupplyLength(OrigDemandReservEntry);

            SupplyReservEntry.Get(OrigDemandReservEntry."Entry No.", true);
            ReservEngineMgt.CancelReservation(OrigDemandReservEntry);

            if DemandReservEntry.Get(OrigDemandReservEntry."Entry No.", false) then
                ReservEngineMgt.CloseSurplusTrackingEntry(DemandReservEntry);

            MergeReserveEntriesForSameLot(SupplyReservEntry);

            Length."Lot No." := '';
            Length."Reservation Entry No" := 0;
            Length.Validate("Length Actual", Length."Length In order Unit");
            Length."Status Issue" := "I4C Length Status Issue"::Open;
            Length."Is Cutting Required" := false;

            Length.Modify(true);

            if (OrigLength."Status Issue" = "I4C Length Status Issue"::ReservedOrdered) and (ShouldDeleteSupply) then begin
                ValidateAndDeleteSupplyLength(SupplyLength);
            end;

            Commit();
        end;
    end;

    procedure AutoReserveUnassignedLengths(
        var Length: Record "I4C Lengths"
    )
    var
        ItemLedgerEntry: Record "Item Ledger Entry";
        Item: Record Item;
    begin
        if Length."Lot No." <> '' then
            exit;

        Item := Length.GetItem();

        ItemLedgerEntry.SetRange("Item No.", Length."Item No.");
        ItemLedgerEntry.FindLinesWithItemToPlan(Item, false);
        ItemLedgerEntry.SetRange("Location Code", Length.GetLocationCode());

        ItemLedgerEntry.SetFilter("Remaining Quantity", '>=%1', length.GetUnderDeliveryValueInBaseUnits());

        if ItemLedgerEntry.FindSet() then
            repeat
                //QtyAvailable := ItemLedgerEntry."Remaining Quantity" - ItemLedgerEntry."Reserved Quantity";
                ItemLedgerEntry.CalcFields("Reserved Quantity");

                if ItemLedgerEntry."Reserved Quantity" = 0 then begin
                    // Reserve available quantity
                    ReserveLengthFromItemLedgerEntry(Length, ItemLedgerEntry);

                    break;
                end;
            until ItemLedgerEntry.Next() = 0;
    end;

    procedure GetSupplyLength(
        DemandReservEntry: Record "Reservation Entry"): Record "I4C Lengths"
    var
        SupplyLength: Record "I4C Lengths";
        SupplyReservEntry: Record "Reservation Entry";
    begin
        if SupplyReservEntry.Get(DemandReservEntry."Entry No.", not DemandReservEntry.Positive) then begin
            SupplyLength.SetSourceFilter(SupplyReservEntry."Source Type", SupplyReservEntry."Source Subtype", SupplyReservEntry."Source ID", SupplyReservEntry."Source Ref. No.", false);
            SupplyLength.SetSourceFilter(SupplyReservEntry."Source Batch Name", SupplyReservEntry."Source Prod. Order Line");
            SupplyLength.SetRange("Lot No.", SupplyReservEntry."Lot No.");
            SupplyLength.SetRange("Status Receipt", "I4C Length Status Receipt"::Open);

            if SupplyLength.FindFirst() then
                exit(SupplyLength);
        end;
    end;

    procedure ValidateAndDeleteSupplyLength(var SupplyLength: Record "I4C Lengths")
    var
        ProdOrder: Record "Production Order";
        ProdOrderLine: Record "Prod. Order Line";
        AssemblyHeader: Record "Assembly Header";
    begin
        if SupplyLength.IsEmpty() then
            exit;

        case SupplyLength."Source Type" of
            Database::"Prod. Order Line":
                begin
                    DeleteSupplyLengthForProdOrderLine(SupplyLength);
                end;
            Database::"Assembly Header":
                begin
                    DeleteSupplyLengthForAsmHeader(SupplyLength);
                end;
        end;
    end;

    local procedure DeleteSupplyLengthForProdOrderLine(var SupplyLength: Record "I4C Lengths")
    var
        ProdOrderLine: Record "Prod. Order Line";
        ProdOrder: Record "Production Order";
    begin
        ProdOrder.Reset();
        ProdOrder.SetRange("No.", SupplyLength."Source ID");
        ProdOrder.SetRange("I4C Is Cutting Order", true);
        ProdOrder.SetRange(Status, ProdOrder.Status::Released);

        if ProdOrder.FindSet() then begin
            if ProdOrderLine.Get(ProdOrder.Status, ProdOrder."No.", SupplyLength."Source Prod. Order Line") then begin
                if ProdOrderLine.Quantity = SupplyLength."Length Actual" then begin
                    ProdOrder.Delete(true);
                    Message(ProdOrderDeleteMessage, ProdOrder."No.");
                end
                else begin
                    SupplyLength.Delete(true);
                    Message(SupplyLengthDeletedMessage);
                end;
            end;
        end;
    end;

    local procedure DeleteSupplyLengthForAsmHeader(var SupplyLength: Record "I4C Lengths")
    var
        AsmHeader: Record "Assembly Header";
    begin
        AsmHeader.Reset();
        AsmHeader.SetRange("No.", SupplyLength."Source ID");
        AsmHeader.SetRange("I4C Is Cutting Order", true);

        if AsmHeader.FindSet() then begin
            if SupplyLength."Length Actual" = AsmHeader.Quantity then begin
                AsmHeader.Delete(true);
                Message(AssemblyOrderDeleteMessage, AsmHeader."No.");
            end
            else begin
                SupplyLength.Delete(true);
                Message(SupplyLengthDeletedMessage);
            end;
        end;
    end;

    var
        ReservEngineMgt: Codeunit "Reservation Engine Mgt.";
        ReservMgt: Codeunit "Reservation Management";
        ProdOrderDeleteMessage: Label 'The Production order %1 has been deleted.';
        SupplyLengthDeletedMessage: Label 'The selected length is linked to a cutting order. Unreserving has resulted in a reduced cutting order length.';
        AssemblyOrderDeleteMessage: Label 'The Assembly order %1 has been deleted as its length supply has been fully cancelled.';


}