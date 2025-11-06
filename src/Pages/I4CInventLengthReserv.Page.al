page 50122 "I4C Inventory - Length Reserv"
{
    PageType = ListPart;
    SourceTable = "Item Ledger Entry";
    ApplicationArea = All;
    Caption = ' ';
    Editable = false;

    layout
    {
        area(content)
        {
            repeater(InventoryGroup)
            {
                Caption = 'Inventory';

                field(QtyToReserve; QtyAvailable)
                {
                    ApplicationArea = Reservation;
                    Caption = 'Available Quantity';
                    DecimalPlaces = 0 : 5;
                    Editable = false;
                    ToolTip = 'Specifies the quantity of the item that is available for reservation.';
                }

                field("Inventory Lot No."; Rec."Lot No.")
                {
                    ApplicationArea = Reservation;
                }

                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = Reservation;
                    Visible = false;
                }

                field("Reserved Quantity"; Rec."Reserved Quantity")
                {
                    ApplicationArea = Reservation;
                }

                field("Remaining Quantity"; Rec."Remaining Quantity")
                {
                    Caption = 'Total Quantity';
                    ApplicationArea = Reservation;
                }

            }
        }
    }

    // trigger OnAfterGetRecord()
    // begin
    //     clear(itemLedgerEntryGlobal);

    //     itemLedgerEntryGlobal.Get(rec."Entry No.");

    // end;

    procedure SetItemFilter(
        itemNo: Code[20])
    var
        item: Record Item;
    begin
        item.Get(itemNo);

        Rec.FindLinesWithItemToPlan(item, false);
        Rec.SetFilter("Remaining Quantity", '>0');
    end;


    procedure SetLengthFilter(
        length: Decimal)
    begin
        Rec.ClearMarks();
        Rec.MarkedOnly(false);

        if Rec.FindSet(false) then begin
            repeat
                Rec.CalcFields("Reserved Quantity");

                if (Rec."Remaining Quantity" - Rec."Reserved Quantity" >= length) then
                    Rec.Mark(true);

            until Rec.Next() = 0
        end;

        Rec.MarkedOnly(true);

        CurrPage.Update(false);
    end;


    procedure SetLocationFilter(Loc: Code[10])
    begin
        Rec.FilterGroup(2);
        Rec.SetRange("Location Code", Loc);
        Rec.FilterGroup(0);
        CurrPage.Update(false);
    end;

    procedure getSelectedRecord(): Record "Item Ledger Entry"
    begin
        exit(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.GetReservationQty(QtyReserved, QtyAvailable);
    end;

    protected var
        QtyAvailable: Decimal;
        QtyReserved: Decimal;
}
