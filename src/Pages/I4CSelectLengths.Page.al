page 50140 "I4C Select Lengths"
{
    PageType = List;
    SourceTable = "I4C Lengths";
    ApplicationArea = All;
    Caption = 'Select Lengths For Posting';
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Select"; Rec.Post)
                {
                    Caption = 'Select';
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnDrillDown()
                    begin

                    end;
                }

                field("Lot No."; Rec."Lot No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Length"; Rec."Length Actual")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Status Issue"; Rec."Status Issue")
                {
                    ApplicationArea = All;
                    Visible = IsIssue;
                    Editable = false;
                }

                field("Status Receipt"; Rec."Status Receipt")
                {
                    ApplicationArea = All;
                    Visible = not IsIssue;
                    Editable = false;
                }

                field("Is Cutting Required"; Rec."Is Cutting Required")
                {
                    ApplicationArea = All;
                    Visible = IsIssue;
                    Editable = false;
                }

                field("Start Length"; Rec."Is Start Length")
                {
                    ApplicationArea = All;
                    Visible = IsProduction;
                }
            }
        }
    }
    actions
    {
        area(processing)
        {
            action(SelectAll)
            {
                Caption = 'Select All';
                Image = Confirm;
                ApplicationArea = All;
                Promoted = true;
                PromotedCategory = Process;

                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                            Rec.Post := true;
                            Rec.Modify(false);
                        until Rec.Next() = 0;

                    CurrPage.Update(false);
                end;
            }

            action(UnselectAll)
            {
                Caption = 'Unselect All';
                Image = Cancel;
                ApplicationArea = All;
                Promoted = true;
                PromotedCategory = Process;

                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                            Rec.Post := false;
                            Rec.Modify(false);
                        until Rec.Next() = 0;

                    CurrPage.Update(false);
                end;
            }

            action(EditLengths)
            {
                Caption = 'Edit Lengths';
                ToolTip = 'Edit the fields of existing length records.';
                Image = EditLines;
                Promoted = true;
                PromotedCategory = Process;
                Visible = ShowEditLengths;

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
                        rec.validate("Length Actual", NewLength);
                        rec.Validate("Length In order Unit", NewLength);

                        CurrPage.Update(true);
                    end;
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsIssue := Rec.IsIssue();
        IsRecipt := Rec.IsReciept();
        IsProduction := Rec.IsProduction();
        ShowEditLengths := CanShowEditLengths();
    end;

    local procedure CanShowEditLengths(): Boolean
    begin
        case Rec."Source Type" of
            Database::"Purchase Line":
                exit(false);
        end;

        if not IsIssue then
            exit(true);

    end;

    var
        IsIssue: Boolean;
        IsRecipt: Boolean;
        IsProduction: Boolean;
        ShowEditLengths: Boolean;
}