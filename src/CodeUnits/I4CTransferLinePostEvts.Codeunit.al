codeunit 50147 "I4C TransferOrder-Post Receipt"
{
    [EventSubscriber(ObjectType::Codeunit, codeunit::"TransferOrder-Post Receipt", 'OnBeforeWriteDownDerivedLines', '', true, false)]
    local procedure OnBeforeWriteDownDerivedLines(var TransferLine: Record "Transfer Line"; SuppressCommit: Boolean; var TransferLine2: Record "Transfer Line"; var ReservationLine: Record "Reservation Entry"; var TempDerivedSpecification: Record "Tracking Specification" temporary; var IsHandled: Boolean)
    var
        Lengths: Record "I4C Lengths";
        First: Boolean;
        FilterText: Text;
        TransferReceiveReserveEntry: Record "Reservation Entry";
    begin
        First := true;
        Lengths.SetRange("Source Type", Database::"Transfer Line");
        Lengths.SetRange("Source SystemId", TransferLine.SystemId);
        Lengths.SetRange("Post", true);

        if Lengths.FindSet() then begin
            repeat
                TransferReceiveReserveEntry.Reset();
                TransferReceiveReserveEntry.SetRange("Source Type", Database::"Transfer Line");
                TransferReceiveReserveEntry.SetRange("Source ID", TransferLine."Document No.");
                TransferReceiveReserveEntry.SetRange("Source Prod. Order Line", TransferLine."Line No.");
                TransferReceiveReserveEntry.SetRange("Source Subtype", "Transfer Direction"::Inbound);
                TransferReceiveReserveEntry.SetRange("Lot No.", Lengths."Lot No.");

                if TransferReceiveReserveEntry.FindSet() then begin
                    repeat
                        if not First then
                            FilterText += '|';
                        FilterText += Format(TransferReceiveReserveEntry."Source Ref. No.");
                        First := false;
                    until TransferReceiveReserveEntry.Next() = 0;
                end;
            until Lengths.Next() = 0;
        end;

        TransferLine2.SetFilter("Line No.", FilterText);
    end;

}
