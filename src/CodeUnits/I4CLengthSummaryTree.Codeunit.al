codeunit 50122 "I4C LengthSummaryTree"
{
    procedure LoadBreakdownFromPurchase(PurchLine: Record "Purchase Line"): Text
    begin
        exit(BuildLoadbreakdown(
                Database::"Purchase Line",
                PurchLine.SystemId,
                PurchLine."Unit of Measure Code"
        ));
    end;

    procedure LoadBreakdownFromSales(SalesLine: Record "Sales Line"): Text
    begin
        exit(BuildLoadbreakdown(
                Database::"Sales Line",
                SalesLine.SystemId,
                SalesLine."Unit of Measure Code"
        ));
    end;

    procedure LoadBreakdownFromTreansfer(TrasnferLine: Record "Transfer Line"): Text
    begin
        exit(BuildLoadbreakdown(
                Database::"Transfer Line",
                TrasnferLine.SystemId,
                TrasnferLine."Unit of Measure Code"
        ));
    end;

    local procedure BuildLoadbreakdown(
        SourceType: Integer;
        SystemId: Guid;
        UnitOfMeassure: Code[10]
    ): Text
    var
        JsonArray: JsonArray;
        JsonObj: JsonObject;
        JsonTxt: Text;
        // grouping helpers
        GroupCounts: Dictionary of [Decimal, Integer];
        LenVal: Decimal;
        Cnt: Integer;

        Lengths: Record "I4C Lengths";
    begin
        Clear(JsonArray);
        Clear(GroupCounts);

        // Collect and group
        Lengths.Reset();
        Lengths.SetRange("Source Type", SourceType);
        Lengths.SetRange("Source SystemId", SystemId);

        Lengths.SetCurrentKey("Length Actual");
        Lengths.SetAscending("Length Actual", true);

        if Lengths.FindSet() then
            repeat
                LenVal := Lengths."Length Actual"; // group by this value
                if GroupCounts.ContainsKey(LenVal) then begin
                    GroupCounts.Get(LenVal, Cnt);
                    Cnt += 1;
                    GroupCounts.Set(LenVal, Cnt);
                end else
                    GroupCounts.Add(LenVal, 1);
            until Lengths.Next() = 0;


        // Build JSON: one object per unique length
        foreach LenVal in GroupCounts.Keys do begin
            GroupCounts.Get(LenVal, Cnt);
            Clear(JsonObj);
            JsonObj.Add('Qty', Cnt);
            JsonObj.Add('Length', LenVal); // stays numeric in JSON
            JsonObj.Add('Unit', UnitOfMeassure);
            JsonArray.Add(JsonObj);
        end;

        JsonArray.WriteTo(JsonTxt);
        exit(JsonTxt);
    end;
}