codeunit 50146 "I4C Transfer Line-Reserve Evts"
{
    [EventSubscriber(ObjectType::Codeunit, codeunit::"Transfer Line-Reserve", 'OnTransferTransferToItemJnlLineTransferFields', '', true, false)]
    local procedure OnTransferTransferToItemJnlLineTransferFields(var ReservationEntry: Record "Reservation Entry"; var TransferLine: Record "Transfer Line"; var ItemJournalLine: Record "Item Journal Line"; TransferQty: Decimal; Direction: Enum "Transfer Direction"; var IsHandled: Boolean)
    var
        Lengths: Record "I4C Lengths";
        Item: Record Item;
        PositiverReservationEntry: Record "Reservation Entry";
        SourceTransferLine: Record "Transfer Line";
    begin

        if Item.Get(TransferLine."Item No.") then
            if not Item."I4C Is Length Item" then
                exit;

        Lengths.SetRange("Source Type", Database::"Transfer Line");
        Lengths.SetRange("Post", true);
        Lengths.SetRange("Lot No.", ReservationEntry."Lot No.");
        if "Transfer direction"::Outbound = Direction then begin

            Lengths.SetRange("Source SystemId", TransferLine.SystemId);

            if Lengths.FindSet() then begin

                if Lengths."Is Cutting Required" then
                    Error('Please perform cutting for lot %1 before shipping.', Lengths."Lot No.");

                Lengths."Status Issue" := Lengths."Status Issue"::Shipped;
                lengths.Post := false;
                Lengths.Modify(false);
            end
            else begin
                IsHandled := true;
            end;
        end
        else begin
            if SourceTransferLine.Get(TransferLine."Document No.", TransferLine."Derived From Line No.") then begin

                Lengths.SetRange("Source SystemId", SourceTransferLine.SystemId);

                if Lengths.FindSet() then begin

                    if Lengths."Is Cutting Required" then
                        Error('Please perform cutting for lot %1 before shipping.', Lengths."Lot No.");

                    Lengths."Status Issue" := Lengths."Status Issue"::Sold;
                    Lengths.Modify(false);
                end
                else begin
                    IsHandled := true;
                end;
            end;
        end;
    end;


}
