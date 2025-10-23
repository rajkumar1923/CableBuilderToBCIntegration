codeunit 50137 "I4C Assembly Line Mgt Evts"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Assembly Line Management", 'OnUpdateAssemblyLinesOnAfterCopyAssemblyData', '', true, false)]
    // local procedure OnUpdateAssemblyLinesOnAfterCalcShouldReplaceAsmLines(AssemblyHeader: Record "Assembly Header"; TempAssemblyLine: Record "Assembly Line" temporary; var ShouldReplaceAsmLines: Boolean)
    local procedure OnUpdateAssemblyLinesOnAfterCopyAssemblyData(var AssemblyLine: Record "Assembly Line"; var ReplaceLinesFromBOM: Boolean)
    var
        ReservEntryNeg: Record "Reservation Entry";
        AssemblyHeader: Record "Assembly Header";
        Item: Record Item;
    begin

        AssemblyHeader.Reset();
        AssemblyHeader.SetRange("No.", AssemblyLine."Document No.");

        if (AssemblyHeader.FindSet()) then begin
            Item.Get(AssemblyHeader."Item No.");

            if Item."I4C Is Length Item" then begin
                ReservEntryNeg.Reset();
                ReservEntryNeg.SetRange("Source ID", AssemblyHeader."No.");
                ReservEntryNeg.SetRange("Source Type", Database::"Assembly Line");
                ReservEntryNeg.SetRange("Source Subtype", AssemblyLine."Document Type");
                ReservEntryNeg.SetRange("Reservation Status", ReservEntryNeg."Reservation Status"::Reservation);

                if (ReservEntryNeg.FindSet()) then
                    repeat

                        ReservEntryNeg."Lot No." := '';
                        ReservEntryNeg.Modify();

                    until ReservEntryNeg.Next() = 0;
            end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Assembly Line Management", 'OnAfterUpdateAssemblyLines', '', true, false)]
    local procedure OnAfterUpdateAssemblyLines(var AsmHeader: Record "Assembly Header"; OldAsmHeader: Record "Assembly Header"; FieldNum: Integer; ReplaceLinesFromBOM: Boolean; CurrFieldNo: Integer; CurrentFieldNum: Integer)
    var
        LotNo: Code[50];
        ReservEntryNeg: Record "Reservation Entry";
        ReservEntryPos: Record "Reservation Entry";
        EntryNo: Integer;
        Item: Record Item;
    begin

        ReservEntryNeg.Reset();
        ReservEntryNeg.SetRange("Source ID", AsmHeader."No.");
        ReservEntryNeg.SetRange("Source Type", Database::"Assembly Line");
        ReservEntryNeg.SetRange("Source Subtype", AsmHeader."Document Type");
        ReservEntryNeg.SetRange("Reservation Status", ReservEntryNeg."Reservation Status"::Reservation);

        if (ReservEntryNeg.FindSet()) then
            repeat
                Item.Get(ReservEntryNeg."Item No.");

                if Item."I4C Is Length Item" then begin
                    EntryNo := ReservEntryNeg."Entry No.";

                    if ReservEntryPos.Get(EntryNo, true) then begin
                        LotNo := ReservEntryPos."Lot No."
                    end;

                    ReservEntryNeg."Lot No." := LotNo;
                    ReservEntryNeg.Modify();
                end;
            until ReservEntryNeg.Next() = 0;
    end;
}