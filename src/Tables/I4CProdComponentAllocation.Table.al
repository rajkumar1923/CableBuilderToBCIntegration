table 50114 "I4C Prod Components Allocation"
{
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            AutoIncrement = true;
        }

        field(10; "Prod. Order No."; Code[20])
        {

        }

        field(11; "Prod. Order Line No."; Integer)
        {

        }

        field(12; "Prod. Order Component No."; Integer)
        {

        } // 5407."Line No."

        field(13; "Length Entry No."; Integer)
        {
            TableRelation = "I4C Lengths"."Entry No.";
        }

        field(20; "Component Item No."; Code[20])
        {
            TableRelation = Item;
        }

        field(21; "Component Variant Code"; Code[10])
        {

        }

        field(22; "Location Code"; Code[10])
        {

        }

        field(23; "Bin Code"; Code[20])
        {

        }

        field(31; "Supply Lot No."; Code[50])
        {

        }

        field(40; "Qty Allocated (Base)"; Decimal)
        {

        }

        // field(50; "Status"; Option Draft,Confirmed,Cancelled,Partial) {}
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }

        key(K1; "Length Entry No.", "Prod. Order Component No.")
        {

        }

        key(K2; "Prod. Order No.", "Prod. Order Component No.")
        {

        }

    }

    procedure GetNeededQtyBase(): Decimal
    var
        ProdOrderComponent: Record "Prod. Order Component";
        Length: Record "I4C Lengths";
    begin
        if ProdOrderComponent.Get(
                            ProdOrderComponent.Status::Released,
                            "Prod. Order No.",
                            "Prod. Order Line No.",
                            "Prod. Order Component No.")
                    then begin
            if Length.Get("Length Entry No.") then
                exit(Length.GetQtyNeededInBaseUnits(ProdOrderComponent, false));
        end;

        exit(0);
    end;

    procedure GetPostingQtyForReservationEntry(var ReservEntry: Record "Reservation Entry"; Var ProdOrderComponent: Record "Prod. Order Component"): Decimal
    var
        Allocation: Record "I4C Prod Components Allocation";
        Lengths: Record "I4C Lengths";
        PostingQty: Decimal;
        ReservEntryReceipt: Record "Reservation Entry";
    begin
        ReservEntryReceipt.Get(ReservEntry."Entry No.", not ReservEntry.Positive);

        Allocation.SetRange("Prod. Order No.", ReservEntry."Source ID");
        Allocation.SetRange("Prod. Order Line No.", ReservEntry."Source Prod. Order Line");
        Allocation.SetRange("Prod. Order Component No.", reservEntry."Source Ref. No.");
        Allocation.SetRange("Supply Lot No.", ReservEntryReceipt."Lot No.");

        if (Allocation.FindSet()) then
            repeat
                if Lengths.Get(Allocation."Length Entry No.") then begin
                    if (Lengths."Post") and (lengths."Status Receipt" = Lengths."Status Receipt"::Open) then
                        PostingQty += Allocation."Qty Allocated (Base)";
                end;
            until Allocation.Next() = 0;

        exit(PostingQty);
    end;
}
