page 50128 "I4C Len Cutting"
{
    PageType = List;
    ApplicationArea = All;
    Caption = 'Length Cutting';
    SourceTable = "I4C Len Cutting Input Len";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(content)
        {
            group(MotherDrums)
            {
                Caption = 'Mother Drum Details';

                repeater(Parent)
                {
                    field(Selected; Rec.Selected)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        var
                            Child: Record "I4C Len Cutting Output Len";
                        begin
                            // Propagate selection to children of this parent (same Session + Item + Lot)
                            Child.Reset();
                            Child.SetRange("Session Id", Rec."Session Id");
                            Child.SetRange("Item No.", Rec."Item No.");
                            Child.SetRange("Input Lot No.", Rec."Lot No.");
                            Child.ModifyAll(Selected, Rec.Selected, true);
                        end;
                    }

                    field("Item No."; Rec."Item No.")
                    {
                        ApplicationArea = All;
                    }

                    field("Lot No."; Rec."Lot No.")
                    {
                        ApplicationArea = All;
                    }

                    field("Location Code"; Rec."Location Code")
                    {
                        ApplicationArea = All;
                    }

                    field("No. of Cuts"; Rec."No. of Cuts")
                    {
                        ApplicationArea = All;
                        Editable = false;
                    }
                }
            }
            group(Cuts)
            {
                Caption = 'Cuts';

                part(Child; "I4C Len Cutting Cuts Subpage")
                {
                    // Auto-filter child by currently selected parent row
                    SubPageLink = "Item No." = FIELD("Item No."), "Input Lot No." = FIELD("Lot No.");
                }
            }
        }
    }

    actions
    {
        area(Promoted)
        {
            actionref(ProcessCutting_Prompted; ProcessCutting)
            {

            }
            actionref(ProcessCuttingOrder_Prompted; ProcessCuttingOrder)
            {

            }
        }

        area(processing)
        {
            action(ProcessCutting)
            {
                ApplicationArea = Reservation;
                Caption = 'Process Cutting(Journal)';
                Image = AutoReserve;
                ToolTip = 'Automatically process the cutting for selected lengths by posting Reclassification journal.';

                trigger OnAction()
                var
                    CuttingProcessor: Codeunit "I4C Length Cutting Processor";
                begin
                    CuttingProcessor.ProcessCuttingFromLenCuttingSession(SessionId);

                    LoadData();
                end;
            }

            action(ProcessCuttingOrder)
            {
                ApplicationArea = Reservation;
                Caption = 'Process Cutting(Order)';
                Image = AutoReserve;
                ToolTip = 'Automatically process the cutting for selected lengths by creating a Sales Order.';

                trigger OnAction()
                var
                    CuttingUsingProd: Codeunit "I4C Cutting Using Prod";
                    CuttingUsingAssembly: Codeunit "I4C Len Cutting Order Process";
                    CableParam: Record "I4C Cable Parameters";
                begin
                    CableParam := CableParam.GetCompanyRecord();

                    case CableParam."Cutting order creation" of
                        "I4C Cutting order creation"::"Production Orders":
                            begin
                                CuttingUsingProd.ProcessCuttingOrders(SessionId);
                            end;
                        "I4C Cutting order creation"::"Assembly Orders":
                            begin
                                CuttingUsingAssembly.ProcessCuttingOrders(SessionId);
                            end;
                    end;

                    LoadData();
                end;
            }
        }
    }

    // ---- Orchestration ----
    var
        SessionId: Guid;
        SourceType: Integer;
        SourceSystemId: Guid;
        Builder: Codeunit "I4C Len Cutting Buffer Builder";

    trigger OnOpenPage()
    begin
        if IsNullGuid(SessionId) then
            SessionId := CreateGuid();

        LoadData();
    end;

    trigger OnClosePage()
    begin
        // Cleanup session data
        Builder.ClearSession(SessionId);
    end;

    procedure SetSession(SessionId: Guid)
    begin
        Rec.Reset();
        Rec.SetRange("Session Id", SessionId);
        CurrPage.Update(false);
    end;

    local procedure LoadData()
    begin
        // (Re)build both buffers from Lengths for the supplied context
        Builder.BuildForContext(SessionId, SourceType, SourceSystemId);

        SetSession(SessionId);
        CurrPage.Child.PAGE.SetSession(SessionId);

        CurrPage.Update(false);
    end;

    procedure SetContext(
        Type: Integer;
        SystemId: Guid
    )
    begin
        SourceType := Type;
        SourceSystemId := SystemId;
    end;
}
