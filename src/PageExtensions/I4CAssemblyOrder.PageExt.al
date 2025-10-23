pageextension 50102 "I4C Assembly Order Ext" extends "Assembly Order"
{
    layout
    {
        addbefore(Quantity)
        {
            field("I4C Number of length"; Rec."I4C Num Of Lengths")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }

            field("I4C Length"; Rec."I4C Length")
            {
                ApplicationArea = All;
                BlankZero = true;
                Editable = IsLengthItem;
            }
        }

        modify(Quantity)
        {
            Editable = not IsLengthItem;
        }

        modify("Quantity to Assemble")
        {
            Editable = not IsLengthItem;

            trigger OnDrillDown()
            var
                IsHandled: Boolean;
                TempLengths: Record "I4C Lengths" temporary;
                Lengths: Record "I4C Lengths";
                TotalToShip: Decimal;
                ActionResult: Action;
                LengthsPage: Page "I4C Select Lengths";
            begin
                IsHandled := false;

                // Allow other extensions to override this AssistEdit
                //OnBeforeQtyToShipAssistEdit(Rec, xRec, IsHandled);
                if IsHandled then
                    exit;

                if isLengthItem then begin
                    Lengths.SetRange("Source Type", Database::"Assembly Header");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Lengths.SetFilter("Status Issue", '<>%1', "I4C Length Status Issue"::Shipped);

                    TempLengths.DeleteAll();
                    if Lengths.FindSet() then
                        repeat
                            TempLengths.Init();
                            TempLengths."Entry No." := Lengths."Entry No.";
                            TempLengths."Reservation Entry No" := Lengths."Reservation Entry No";
                            TempLengths."Lot No." := Lengths."Lot No.";
                            TempLengths."Length Actual" := Lengths."Length Actual";
                            TempLengths."Post" := Lengths."Post";
                            TempLengths."Status Issue" := Lengths."Status Issue";
                            TempLengths."Is Cutting Required" := Lengths."Is Cutting Required";
                            TempLengths.Insert();
                        until Lengths.Next() = 0;


                    ActionResult := Page.RunModal(Page::"I4C Select Lengths", TempLengths);

                    if ActionResult = Action::LookupOK then begin
                        TotalToShip := 0;
                        if TempLengths.FindSet() then
                            repeat
                                if Lengths.Get(TempLengths."Entry No.") then begin
                                    Lengths."Post" := TempLengths."Post";
                                    Lengths.Modify(false);
                                    if Lengths.Post then
                                        TotalToShip += Lengths."Length Actual";
                                end
                            until TempLengths.Next() = 0;
                        Rec.Validate("Quantity to Assemble", TotalToShip);
                        CurrPage.Update();
                    end;
                    //OnAfterQtyToShipAssistEdit(Rec, xRec);
                end;
            end;
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(ShowCuttingLengths)
            {
                ApplicationArea = All;
                Caption = 'Lengths';
                Image = View;

                trigger OnAction()
                var
                    Lengths: Record "I4C Lengths";
                begin
                    Lengths.Reset();
                    Lengths.SetRange("Source Type", Database::"Assembly Header");
                    Lengths.SetRange("Source SystemId", Rec.SystemId);

                    Page.RunModal(Page::"I4C Length View", Lengths);
                end;
            }
        }

        addafter(ShowAvailability_Promoted)
        {
            actionref(ShowCuttingLengths_Promoted; ShowCuttingLengths)
            {
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Item: Record Item;
    begin
        if (Rec."Item No." <> xrec."Item No.") then begin
            Item.Get(Rec."Item No.");
            IsLengthItem := Item."I4C Is Length Item";
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Item: Record Item;
    begin
        if Rec."Item No." <> '' then begin
            Item.Get(Rec."Item No.");

            IsLengthItem := Item."I4C Is Length Item";
        end
        else begin
            IsLengthItem := false;
        end;
    end;

    var
        IsLengthItem: Boolean;
}
