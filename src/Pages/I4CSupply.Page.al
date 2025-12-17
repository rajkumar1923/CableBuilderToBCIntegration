page 50143 "I4C Supply"
{
    PageType = ListPart;
    SourceTable = "I4C Supply";
    SourceTableTemporary = true;
    Caption = ' ';
    Editable = false;

    layout
    {
        area(content)
        {
            repeater(InventoryGroup)
            {
                Caption = 'Inventory';

                field("Type"; Rec."Order Type")
                {
                    ApplicationArea = Reservation;
                }

                field("Source ID"; Rec."Document No")
                {
                    ApplicationArea = Reservation;
                }

                field(QtyToReserve; Rec."Available Quantity")
                {
                    ApplicationArea = Reservation;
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
                    ApplicationArea = Reservation;
                }

            }
        }
    }

    procedure PopulateSupplyList(
        ItemNo: Code[20];
        Location: Code[10];
        ShipmentDate: Date)
    var
        Supply: Codeunit "I4C Supply Population Mgt";
        Item: Record "Item";
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Clear(Rec);

        if Item.Get(ItemNo) then begin
            Supply.PopulateSupply(Rec, Item, Location, ShipmentDate);

            if Rec.FindFirst() then
                CurrPage.Update(false);
        end;
    end;

    procedure PopulateSupplyListForRelatedItems(
        ItemNo: Code[20];
        Location: Code[10];
        ShipmentDate: Date)
    var
        Supply: Codeunit "I4C Supply Population Mgt";
        Item: Record "Item";
        RelatedItems: Record "I4C Related Items";
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Clear(Rec);

        RelatedItems.Reset();
        RelatedItems.SetRange("Item No.", ItemNo);

        if RelatedItems.FindSet() then begin
            repeat
                if Item.Get(RelatedItems."Related Item No.") then begin
                    Supply.PopulateSupply(Rec, Item, Location, ShipmentDate);
                end;
            until RelatedItems.Next() = 0;

            if Rec.FindFirst() then
                CurrPage.Update(false);
        end;

    end;

    procedure FilterSuppliesForDemand(
        Qty: Decimal)
    var
        UserView: Text;
    begin
        Rec.FilterGroup(4);
        Rec.SetFilter("Available Quantity", '>=%1', Qty);
        Rec.FilterGroup(0);

        CurrPage.Update(false);
    end;

    procedure RefreshQtyAfterReservation()
    begin
        Rec.RefreshQty();
    end;

    procedure UpdateSupplyAfterUnreservation(
        ReservEntry: Record "Reservation Entry")
    var
        Supply: Codeunit "I4C Supply Population Mgt";
        UserView: Text;
        NextSupplyEntryNo: Integer;
    begin
        UserView := Rec.GetView(false);

        ClearFilterGroups();

        if Rec.FindFromReservEntry(ReservEntry) then begin
            Rec.RefreshQty();
        end else begin
            ClearFilterGroups();

            if Rec.FindLast() then
                NextSupplyEntryNo += Rec."Entry No."
            else
                NextSupplyEntryNo := 1;

            Supply.InsertSupplyFromReservEntry(NextSupplyEntryNo, Rec, ReservEntry);
        end;

        Rec.SetView(UserView);
        Rec.FindSet();
    end;

    local procedure ClearFilterGroups()
    begin
        Rec.FilterGroup(4);
        Rec.SetView('');
        Rec.FilterGroup(0);
        Rec.SetView('');
    end;
}