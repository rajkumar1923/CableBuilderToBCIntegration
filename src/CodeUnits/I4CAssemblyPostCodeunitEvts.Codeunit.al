codeunit 50129 "I4C Assembly Post CU Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Assembly-Post", 'OnPostHeaderOnBeforePostItemOutput', '', true, false)]
    local procedure OnPostHeaderOnBeforePostItemOutput(var AssemblyHeader: Record "Assembly Header"; var HeaderQty: Decimal; var HeaderQtyBase: Decimal)
    var
        TableContext: Record "I4C Table Context";
        Item: Record Item;
    begin
        Item.Get(AssemblyHeader."Item No.");

        if Item."I4C Is Length Item" then
            TableContext.Create(AssemblyHeader);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Assembly-Post", 'OnPostHeaderOnAfterPostItemOutput', '', true, false)]
    local procedure OnPostHeaderOnAfterPostItemOutput(var AssemblyHeader: Record "Assembly Header"; var HeaderQty: Decimal; var HeaderQtyBase: Decimal)
    var
        TableContext: Record "I4C Table Context";
        Item: Record Item;
    begin
        Item.Get(AssemblyHeader."Item No.");

        if Item."I4C Is Length Item" then
            TableContext.Delete(AssemblyHeader);
    end;
}