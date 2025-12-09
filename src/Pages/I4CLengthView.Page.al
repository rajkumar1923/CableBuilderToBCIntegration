page 50100 "I4C Length View"
{
    PageType = List;
    SourceTable = "I4C Lengths";
    ApplicationArea = All;
    Caption = 'Lengths';
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = true;
    UsageCategory = Lists;


    layout
    {
        area(content)
        {
            repeater(Group)
            {

                Editable = false;

                field("Length"; Rec."Length Actual")
                {
                    ApplicationArea = All;
                }

                field("Lot No."; Rec."Lot No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Status Issue"; Rec."Status Issue")
                {
                    Caption = 'Status';
                    ApplicationArea = All;
                    StyleExpr = StatusStyle;
                    Visible = IsIssue and not IsTransfer;
                }

                field("Status Receipt"; Rec."Status Receipt")
                {
                    Caption = 'Status';
                    ApplicationArea = All;
                    Visible = not IsIssue;
                }

                field("Trasnfer Status Issue"; GetTrasnferLengthStatus())
                {
                    Caption = 'Status';
                    ApplicationArea = All;
                    StyleExpr = StatusStyle;
                    Visible = IsTransfer;
                }

                field("Is Cutting Required"; Rec."Is Cutting Required")
                {
                    ApplicationArea = All;
                    Visible = IsIssue and not IsSalesQuote;
                }

                //Fields Visibility as false

                field("Length In order Unit"; Rec."Length In order Unit")
                {
                    ApplicationArea = All;
                    Visible = false;
                }

                field("Location Code"; Rec.GetLocationCode())
                {
                    ApplicationArea = All;
                    Visible = false;
                }
                field("Tolerance Type"; Rec."Tolerance Type")
                {
                    ApplicationArea = All;
                    Visible = false;
                }

                field("Under Delivery"; Rec."Under Delivery")
                {
                    ApplicationArea = All;
                    Visible = false;
                }

                field("Over Delivery"; Rec."Over Delivery")
                {
                    ApplicationArea = All;
                    Visible = false;
                }

                field("Under Delivery Value"; Rec.GetUnderDeliveryValue)
                {
                    Caption = 'Under Delivery Value';
                    Visible = false;
                    ApplicationArea = All;
                }

                field("Over Delivery Value"; Rec.GetOverDeliveryValue)
                {
                    Caption = 'Over Delivery Value';
                    Visible = false;
                    ApplicationArea = All;
                }
            }
        }

        area(factboxes)
        {
            part(ToleranceDetails; "I4C Lengths FactBox")
            {
                SubPageLink = "Entry No." = field("Entry No.");
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(processing)
        {
            action(EditLengths)
            {
                Caption = 'Edit Lengths';
                ToolTip = 'Edit the fields of existing length records.';
                Image = EditLines;
                Promoted = true;
                PromotedCategory = Process;

                trigger OnAction()
                var
                    ShouldUpdateLength: Boolean;
                    NewLength: Decimal;
                    ShouldUpdateTolerance: Boolean;
                    NewToleranceType: Enum "I4C Tolerance Type";
                    NewUnderDelivery: Integer;
                    NewOverDelivery: Integer;
                    SelectedLengths: Record "I4C Lengths";
                    EditPage: Page "I4C Edit Lengths";
                    IsReservationBroken: Boolean;
                    DemandLength: Record "I4C Lengths";
                    LengthUpdateHdlr: Codeunit "I4C Length Update Handler";
                begin

                    if (editPage.RunModal() = Action::OK) then begin

                        EditPage.GetValues(
                                        ShouldUpdateLength,
                                        NewLength,
                                        ShouldUpdateTolerance,
                                        NewToleranceType,
                                        NewUnderDelivery,
                                        NewOverDelivery);

                        CurrPage.SetSelectionFilter(SelectedLengths);

                        if SelectedLengths.FindSet(true) then
                            repeat
                                if not SelectedLengths.IsIssue()
                                or (SelectedLengths.IsLengthEditable()) then begin

                                    if ShouldUpdateLength then begin
                                        SelectedLengths.Validate("Length In order Unit", NewLength);
                                        SelectedLengths.Validate("Length Actual", NewLength);

                                        IsReservationBroken := LengthUpdateHdlr.ValidateAndBreakReservationForDemand(SelectedLengths, DemandLength);
                                    end;


                                    if ShouldUpdateTolerance then begin
                                        SelectedLengths."Tolerance Type" := NewToleranceType;
                                        SelectedLengths.Validate("Under Delivery", NewUnderDelivery);
                                        SelectedLengths.Validate("Over Delivery", NewOverDelivery);
                                    end;

                                    SelectedLengths.Modify(true);
                                end;

                                if IsReservationBroken then
                                    LengthUpdateHdlr.ReserveFromSupplyLength(SelectedLengths, DemandLength);

                            until SelectedLengths.Next() = 0;
                    end;
                end;
            }
        }
    }

    procedure GetTrasnferLengthStatus(): Text[30]
    begin
        if (Rec."Source Type" = Database::"Transfer Line")
        and (rec."Status Issue" = "I4C Length Status Issue"::Sold) then
            exit('Received')
        else
            exit(Format(Rec."Status Issue"));
    end;


    trigger OnAfterGetRecord()
    begin
        statusStyle := Rec.GetIssueStatusStyleText();
        IsIssue := Rec.IsIssue();
        IsTransfer := Rec.IsTransfer();
        IsSalesQuote := Rec.IsSalesQuote();
    end;

    var
        StatusStyle: Text;
        IsIssue: Boolean;
        IsTransfer: Boolean;
        IsSalesQuote: Boolean;

}
