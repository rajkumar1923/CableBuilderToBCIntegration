codeunit 50130 "I4C SalesQuoteToOrder Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Quote to Order", 'OnAfterInsertSalesOrderLine', '', true, false)]
    local procedure OnAfterInsertSalesOrderLine(
        var SalesOrderLine: Record "Sales Line";
        SalesQuoteLine: Record "Sales Line")
    var
        Item: Record Item;
    begin
        if (SalesOrderLine."No." = '') then
            exit;

        if not Item.Get(SalesOrderLine."No.") then
            exit;

        if not Item."I4C Is Length Item" then
            exit;
        InsertSalesLengthsFromQuote(SalesOrderLine, SalesQuoteLine);
    end;

    procedure InsertSalesLengthsFromQuote(var SalesOrderLine: Record "Sales Line"; SalesQuoteLine: Record "Sales Line")
    var
        SalesQuoteLengths: Record "I4C Lengths";
        SalesOrderLengths: Record "I4C Lengths";
    begin
        SalesQuoteLengths.Reset();
        SalesQuoteLengths.SetRange("Source Type", Database::"Sales Line");
        SalesQuoteLengths.SetRange("Source SystemId", SalesQuoteLine.SystemId);

        if not SalesQuoteLengths.FindSet() then
            exit;

        repeat
            SalesOrderLengths := SalesQuoteLengths;

            SalesOrderLengths."Entry No." := 0;
            SalesOrderLengths."Source SystemId" := SalesOrderLine.SystemId;
            SalesOrderLengths."Source Subtype" := SalesOrderLine."Document Type".AsInteger();
            SalesOrderLengths."Source ID" := SalesOrderLine."Document No.";
            SalesOrderLengths."Source Ref. No." := SalesOrderLine."Line No.";
            SalesOrderLengths."Status Issue" := SalesOrderLengths."Status Issue"::Open;

            SalesOrderLengths.Insert(true);
        until SalesQuoteLengths.Next() = 0;
    end;
}

