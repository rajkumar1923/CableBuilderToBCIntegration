tableextension 50105 "I4C Prod Order Component Ext" extends "Prod. Order Component"
{
    procedure I4CGetNeededQty(
        OutputQtyBase: Decimal;
        IsStartLength: Boolean): Decimal
    var
        ProdOrderLine: Record "Prod. Order Line";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
        CompQtyBase: Decimal;
        NeededQty: Decimal;
        RoundingPrecision: Decimal;
        Item: Record Item;
        UOMMgt: Codeunit "Unit of Measure Management";
        ProdOrderRtngLine: Record "Prod. Order Routing Line";
    begin
        Item.Get("Item No.");
        RoundingPrecision := Item."Rounding Precision";
        if RoundingPrecision = 0 then
            RoundingPrecision := UOMMgt.QtyRndPrecision();


        ProdOrderLine.Get(Status, "Prod. Order No.", "Prod. Order Line No.");

        CompQtyBase := MfgCostCalcMgt.CalcActNeededQtyBase(ProdOrderLine, Rec, OutputQtyBase);

        ProdOrderRtngLine.Reset();

        I4CSetProdOrderRouteFilter(ProdOrderRtngLine, ProdOrderLine);

        if ProdOrderRtngLine.FindFirst() then begin
            NeededQty :=
              CompQtyBase * (1 + ProdOrderLine."Scrap %" / 100) *
              (1 + ProdOrderRtngLine."Scrap Factor % (Accumulated)");

            if IsStartLength then
                NeededQty += ProdOrderRtngLine."Fixed Scrap Qty. (Accum.)";
        end
        else
            NeededQty :=
                  CompQtyBase * (1 + ProdOrderLine."Scrap %" / 100);

        NeededQty := NeededQty * "Quantity per";

        NeededQty := UOMMgt.RoundToItemRndPrecision(NeededQty / "Qty. per Unit of Measure", RoundingPrecision);

        exit(NeededQty);
    end;

    procedure I4CGetNeededQtyBase(
        OutputQtyBase: Decimal;
        IsStartLength: Boolean): Decimal
    var
        ProdOrderLine: Record "Prod. Order Line";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
        CompQtyBase: Decimal;
        NeededQty: Decimal;
        RoundingPrecision: Decimal;
        Item: Record Item;
        UOMMgt: Codeunit "Unit of Measure Management";
        ProdOrderRtngLine: Record "Prod. Order Routing Line";
    begin
        Item.Get("Item No.");
        RoundingPrecision := Item."Rounding Precision";
        if RoundingPrecision = 0 then
            RoundingPrecision := UOMMgt.QtyRndPrecision();


        ProdOrderLine.Get(Status, "Prod. Order No.", "Prod. Order Line No.");

        CompQtyBase := MfgCostCalcMgt.CalcActNeededQtyBase(ProdOrderLine, Rec, OutputQtyBase);

        ProdOrderRtngLine.Reset();

        I4CSetProdOrderRouteFilter(ProdOrderRtngLine, ProdOrderLine);

        if ProdOrderRtngLine.FindFirst() then begin
            NeededQty :=
              CompQtyBase * (1 + ProdOrderLine."Scrap %" / 100) *
              (1 + ProdOrderRtngLine."Scrap Factor % (Accumulated)");

            if IsStartLength then
                NeededQty += ProdOrderRtngLine."Fixed Scrap Qty. (Accum.)";
        end
        else
            NeededQty :=
                  CompQtyBase * (1 + ProdOrderLine."Scrap %" / 100);

        NeededQty := NeededQty * "Quantity per";

        NeededQty := UOMMgt.RoundToItemRndPrecision(NeededQty, RoundingPrecision);

        exit(NeededQty);
    end;


    procedure I4CSetProdOrderRouteFilter(
       var ProdOrderRtngLine: Record "Prod. Order Routing Line";
        ProdOrderLine: Record "Prod. Order Line"
    )
    begin
        ProdOrderRtngLine.Reset();
        ProdOrderRtngLine.SetRange(Status, Status);
        ProdOrderRtngLine.SetRange("Prod. Order No.", "Prod. Order No.");
        ProdOrderRtngLine.SetRange("Routing Reference No.", ProdOrderLine."Routing Reference No.");
        if "Routing Link Code" <> '' then
            ProdOrderRtngLine.SetRange("Routing Link Code", "Routing Link Code");

    end;
}