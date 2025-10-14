tableextension 50105 "I4C Prod Order Component Ext" extends "Prod. Order Component"
{
    procedure I4CGetNeededQty(OutputQtyBase: Decimal): Decimal
    var
        ProdOrderLine: Record "Prod. Order Line";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
        CompQtyBase: Decimal;
        NeededQty: Decimal;
        RoundingPrecision: Decimal;
        Item: Record Item;
        UOMMgt: Codeunit "Unit of Measure Management";
    begin
        Item.Get("Item No.");
        RoundingPrecision := Item."Rounding Precision";
        if RoundingPrecision = 0 then
            RoundingPrecision := UOMMgt.QtyRndPrecision();


        ProdOrderLine.Get(Status, "Prod. Order No.", "Prod. Order Line No.");

        CompQtyBase := MfgCostCalcMgt.CalcActNeededQtyBase(ProdOrderLine, Rec, OutputQtyBase);

        NeededQty := UOMMgt.RoundToItemRndPrecision(CompQtyBase / "Qty. per Unit of Measure", RoundingPrecision);

        exit(NeededQty);
    end;

    procedure I4CGetNeededQtyBase(OutputQtyBase: Decimal): Decimal
    var
        ProdOrderLine: Record "Prod. Order Line";
        MfgCostCalcMgt: Codeunit "Mfg. Cost Calculation Mgt.";
        CompQtyBase: Decimal;
        NeededQty: Decimal;
        RoundingPrecision: Decimal;
        Item: Record Item;
        UOMMgt: Codeunit "Unit of Measure Management";
    begin
        Item.Get("Item No.");
        RoundingPrecision := Item."Rounding Precision";
        if RoundingPrecision = 0 then
            RoundingPrecision := UOMMgt.QtyRndPrecision();


        ProdOrderLine.Get(Status, "Prod. Order No.", "Prod. Order Line No.");

        CompQtyBase := MfgCostCalcMgt.CalcActNeededQtyBase(ProdOrderLine, Rec, OutputQtyBase);

        NeededQty := UOMMgt.RoundToItemRndPrecision(CompQtyBase, RoundingPrecision);

        exit(NeededQty);
    end;
}