codeunit 50123 "I4C Prod. Comp. Allocation Mgt"
{
    Subtype = Normal;

    procedure ProcessAllocationForProdOrderLine(ProdOrderLine: Record "Prod. Order Line")
    var
        ProdOrderComp: Record "Prod. Order Component";
    begin
        ProdOrderComp.Reset();
        ProdOrderComp.SetRange("Prod. Order No.", ProdOrderLine."Prod. Order No.");
        ProdOrderComp.SetRange("Prod. Order Line No.", ProdOrderLine."Line No.");
        ProdOrderComp.SetRange("Status", ProdOrderLine.Status);
        if ProdOrderComp.FindSet(false) then
            repeat
                AllocateFromReservationsForComponent(ProdOrderComp, ProdOrderLine);
            until ProdOrderComp.Next() = 0;

    end;

    // ============================================
    // Allocation AFTER reservation (Lot-based)
    // Rule: A single length must be fully covered by ONE Lot.
    //       A single Lot may cover multiple lengths, as long
    //       as it fully satisfies each length independently.
    // ============================================

    procedure AllocateFromReservationsForComponent(
        ProdOrderComponent: Record "Prod. Order Component";
        POLine: Record "Prod. Order Line"
    ): Integer
    var
        Length: Record "I4C Lengths";
        LotAvail: Dictionary of [Code[50], Decimal]; // Lot No. -> Available(Base)
        CreatedCount: Integer;
        TotalLenBase: Decimal;

        NeededForLen: Decimal;
        AlreadyAllocatedOnLen: Decimal;
        RemainingToAllocate: Decimal;

        ExistingLot: Code[50];
        ExistingLotAvail: Decimal;

        BestLot: Code[50];
        Found: Boolean;
    begin

        // Build per-Lot availability from existing demand reservations minus our confirmed allocations
        LotAvail := BuildLotAvailability(ProdOrderComponent);

        if LotAvail.Count() = 0 then
            exit(0);

        // Sum of lengths for proportional split
        TotalLenBase := SumAllLengthsBaseOnLine(POLine.SystemId);
        if TotalLenBase = 0 then
            exit(0);

        // Iterate lengths in stable order
        Length.Reset();
        Length.SetRange("Source Type", Database::"Prod. Order Line");
        Length.SetRange("Source SystemId", POLine.SystemId);
        Length.SetCurrentKey("Entry No.");
        if Length.FindSet(false) then
            repeat
                NeededForLen := Length.GetQtyNeededInBaseUnits(ProdOrderComponent);
                AlreadyAllocatedOnLen := GetAllocatedFor(ProdOrderComponent, Length."Entry No.");
                RemainingToAllocate := NeededForLen - AlreadyAllocatedOnLen;

                if RemainingToAllocate <= 0 then
                    continue;

                // A) If this length already has an existing lot, only top-up from the SAME lot
                ExistingLot := GetExistingLotForLength(ProdOrderComponent, Length."Entry No.");
                if ExistingLot <> '' then begin
                    ExistingLotAvail := GetLotAvail(LotAvail, ExistingLot);
                    if ExistingLotAvail >= RemainingToAllocate then begin
                        if UpsertConfirmedAllocationByLot(
                                ProdOrderComponent,
                                Length."Entry No.",
                                ExistingLot,
                                RemainingToAllocate) > 0
                        then
                            CreatedCount += 1;

                        // reduce in-memory availability for subsequent lengths
                        LotAvail.Set(ExistingLot, ExistingLotAvail - RemainingToAllocate);
                    end;
                    // else cannot fully cover from same lot -> skip (no mixing)
                    continue;
                end;

                // B) No existing lot for this length: find ONE lot that fully covers the need (best fit)
                Found := FindBestFitLotToCoverNeed(LotAvail, RemainingToAllocate, BestLot);
                if Found then begin
                    if UpsertConfirmedAllocationByLot(
                            ProdOrderComponent, Length."Entry No.",
                            BestLot, RemainingToAllocate) > 0
                    then
                        CreatedCount += 1;

                    // reduce availability
                    LotAvail.Set(BestLot, GetLotAvail(LotAvail, BestLot) - RemainingToAllocate);
                end;
            // else: no single lot can cover the entire need -> skip

            until Length.Next() = 0;

        exit(CreatedCount);
    end;

    // ------------------------------------------------------------
    // Build per-Lot availability from Reservation Entry minus allocations
    // ------------------------------------------------------------

    local procedure BuildLotAvailability(ProdOrderComponent: Record "Prod. Order Component"): Dictionary of [Code[50], Decimal]
    var
        ReservEntry: Record "Reservation Entry";
        ReservEntry2: Record "Reservation Entry";
        LotAvail: Dictionary of [Code[50], Decimal];
        LotNo: Code[50];
        QtyAbs: Decimal;
    begin

        // Sum abs(Quantity(Base)) of demand-side reservations grouped by Lot No.
        ReservEntry.Reset();
        ReservEntry.SetRange("Source Type", Database::"Prod. Order Component");
        ReservEntry.SetRange("Source ID", ProdOrderComponent."Prod. Order No.");
        ReservEntry.SetRange("Source Prod. Order Line", ProdOrderComponent."Prod. Order Line No.");
        ReservEntry.SetRange("Source Ref. No.", ProdOrderComponent."Line No.");
        ReservEntry.SetRange("Reservation Status", ReservEntry."Reservation Status"::Reservation);
        ReservEntry.SetRange(Positive, false);
        // Only lots that are explicitly tracked

        if ReservEntry.FindSet(false) then
            repeat
                if ReservEntry2.Get(ReservEntry."Entry No.", true) then begin
                    LotNo := ReservEntry2."Lot No.";

                    if LotNo = '' then
                        continue;
                    QtyAbs := Abs(ReservEntry2."Quantity (Base)"); // demand is stored negative

                    // accumulate by lot
                    LotAvail.Set(LotNo, GetLotAvail(LotAvail, LotNo) + QtyAbs);
                end;
            until ReservEntry.Next() = 0;

        // Subtract already allocated qty (confirmed or draft?) – you said allocation is post-reservation; we subtract ALL statuses
        // If you want to subtract only Confirmed, filter Status accordingly.
        DeductAlreadyAllocated(ProdOrderComponent, LotAvail);

        exit(LotAvail);
    end;

    local procedure DeductAlreadyAllocated(ProdOrderComponent: Record "Prod. Order Component"; var LotAvail: Dictionary of [Code[50], Decimal])
    var
        Alloc: Record "I4C Prod Components Allocation";
        LotNo: Code[50];
        AQty: Decimal;
        Cur: Decimal;
    begin
        Alloc.Reset();
        Alloc.SetRange("Prod. Order No.", ProdOrderComponent."Prod. Order No.");
        Alloc.SetRange("Prod. Order Line No.", ProdOrderComponent."Prod. Order Line No.");
        Alloc.SetRange("Prod. Order Component No.", ProdOrderComponent."Line No.");
        // Subtract all allocations mapped to a lot (Confirmed + Draft if you create drafts; here we subtract all)
        if Alloc.FindSet(false) then
            repeat
                LotNo := Alloc."Supply Lot No.";
                if LotNo = '' then
                    continue;
                AQty := Alloc."Qty Allocated (Base)";
                Cur := GetLotAvail(LotAvail, LotNo);
                // Guard against underflow
                if Cur > 0 then
                    LotAvail.Set(LotNo, Max(Cur - AQty, 0));
            until Alloc.Next() = 0;
    end;

    // ------------------------------------------------------------
    // Length math & lookups
    // ------------------------------------------------------------

    local procedure SumAllLengthsBaseOnLine(LineSystemId: Guid): Decimal
    var
        Length: Record "I4C Lengths";
        SumLen: Decimal;
    begin
        Length.Reset();
        Length.SetRange("Source Type", Database::"Prod. Order Line");
        Length.SetRange("Source SystemId", LineSystemId);
        if Length.FindSet(false) then
            repeat
                SumLen += Length."Length Actual"; // <-- replace with your base-UOM length field if different
            until Length.Next() = 0;
        exit(SumLen);
    end;

    local procedure GetAllocatedFor(ProdOrderComponent: Record "Prod. Order Component"; LengthEntryNo: Integer): Decimal
    var
        Alloc: Record "I4C Prod Components Allocation";
        S: Decimal;
    begin
        Alloc.Reset();
        Alloc.SetRange("Prod. Order No.", ProdOrderComponent."Prod. Order No.");
        Alloc.SetRange("Prod. Order Line No.", ProdOrderComponent."Prod. Order Line No.");
        Alloc.SetRange("Prod. Order Component No.", ProdOrderComponent."Line No.");
        Alloc.SetRange("Length Entry No.", LengthEntryNo);
        if Alloc.FindSet(false) then
            repeat
                S += Alloc."Qty Allocated (Base)";
            until Alloc.Next() = 0;
        exit(S);
    end;

    /// Return the existing Lot (if any) already used by this length (Confirmed rows only).
    /// If multiple different lots are already used, we return the first found (lenient).
    local procedure GetExistingLotForLength(
        ProdOrderComponent: Record "Prod. Order Component"; LengthEntryNo: Integer
    ): Code[50]
    var
        Alloc: Record "I4C Prod Components Allocation";
        FirstLot: Code[50];
    begin
        FirstLot := '';
        Alloc.Reset();
        Alloc.SetRange("Prod. Order No.", ProdOrderComponent."Prod. Order No.");
        Alloc.SetRange("Prod. Order Line No.", ProdOrderComponent."Prod. Order Line No.");
        Alloc.SetRange("Prod. Order Component No.", ProdOrderComponent."Line No.");
        Alloc.SetRange("Length Entry No.", LengthEntryNo);
        if Alloc.FindSet(false) then
            repeat
                if FirstLot = '' then
                    FirstLot := Alloc."Supply Lot No."
                else
                    if FirstLot <> Alloc."Supply Lot No." then
                        exit(FirstLot); // lenient; alternatively Error(...) to enforce cleanup
            until Alloc.Next() = 0;

        exit(FirstLot);
    end;

    // ------------------------------------------------------------
    // Lot choosing & availability helpers
    // ------------------------------------------------------------

    /// Pick ONE lot that can fully cover NeedBase.
    /// Strategy: choose the lot with the smallest surplus (best fit).
    local procedure FindBestFitLotToCoverNeed(
        var LotAvail: Dictionary of [Code[50], Decimal];
        NeedBase: Decimal;
        var BestLot: Code[50]
    ): Boolean
    var
        Lot: Code[50];
        Avail: Decimal;
        Surplus: Decimal;
        BestSurplus: Decimal;
        Found: Boolean;
    begin
        Found := false;
        BestSurplus := 0;
        BestLot := '';

        foreach Lot in LotAvail.Keys do begin
            Avail := GetLotAvail(LotAvail, Lot);
            if Avail >= NeedBase then begin
                Surplus := Avail - NeedBase;
                if (not Found) or (Surplus < BestSurplus) then begin
                    BestSurplus := Surplus;
                    BestLot := Lot;
                    Found := true;
                    if BestSurplus = 0 then
                        exit(true); // perfect fit
                end;
            end;
        end;

        exit(Found);
    end;

    local procedure GetLotAvail(var LotAvail: Dictionary of [Code[50], Decimal]; LotNo: Code[50]): Decimal
    var
        Val: Decimal;
    begin
        if LotAvail.ContainsKey(LotNo) then begin
            LotAvail.Get(LotNo, Val);
            exit(Val);
        end;
        exit(0);
    end;

    // ------------------------------------------------------------
    // Write allocation rows (Confirmed) by Lot
    // ------------------------------------------------------------

    /// Creates a new confirmed allocation (or top-ups an identical existing row)
    /// keyed by Length + Lot. Does NOT create reservations (they already exist).
    /// Returns 1 if NEW row is inserted; 0 if an existing row was topped-up.
    local procedure UpsertConfirmedAllocationByLot(
        ProdOrderComponent: Record "Prod. Order Component";
        LengthEntryNo: Integer;
        LotNo: Code[50];
        QtyToUseBase: Decimal
    ): Integer
    var
        Alloc: Record "I4C Prod Components Allocation";
        Existing: Record "I4C Prod Components Allocation";
    begin
        if (QtyToUseBase <= 0) or (LotNo = '') then
            exit(0);

        // Combine with existing confirmed allocation for same Length + Lot
        Existing.Reset();
        Existing.SetRange("Prod. Order No.", ProdOrderComponent."Prod. Order No.");
        Existing.SetRange("Prod. Order Line No.", ProdOrderComponent."Prod. Order Line No.");
        Existing.SetRange("Prod. Order Component No.", ProdOrderComponent."Line No.");
        Existing.SetRange("Length Entry No.", LengthEntryNo);
        Existing.SetRange("Supply Lot No.", LotNo);
        // Existing.SetRange(Status, Existing.Status::Confirmed);

        if Existing.FindFirst() then begin
            Existing."Qty Allocated (Base)" += QtyToUseBase;
            Existing.Modify(false);
            exit(0);
        end;

        // Insert NEW confirmed allocation row
        Alloc.Init();
        Alloc."Prod. Order No." := ProdOrderComponent."Prod. Order No.";
        Alloc."Prod. Order Line No." := ProdOrderComponent."Prod. Order Line No.";
        Alloc."Prod. Order Component No." := ProdOrderComponent."Line No.";
        Alloc."Length Entry No." := LengthEntryNo;

        Alloc."Component Item No." := ProdOrderComponent."Item No.";
        Alloc."Component Variant Code" := ProdOrderComponent."Variant Code";
        Alloc."Location Code" := ProdOrderComponent."Location Code";
        Alloc."Bin Code" := ProdOrderComponent."Bin Code";

        Alloc."Supply Lot No." := LotNo;
        // Alloc."Supply ILE Entry No." := 0; // optional to resolve later if you want exact ILE row

        Alloc."Qty Allocated (Base)" := QtyToUseBase;
        // Alloc.Status := Alloc.Status::Confirmed;

        Alloc.Insert(true);
        exit(1);
    end;

    // ------------------------------------------------------------
    // Small utils
    // ------------------------------------------------------------

    local procedure Max(a: Decimal; b: Decimal): Decimal
    begin
        if a > b then exit(a) else exit(b);
    end;
}
