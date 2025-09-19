page 50127 "I4C Len Cutting Cuts Subpage"
{
    PageType = ListPart;
    SourceTable = "I4C Len Cutting Output Len";
    ApplicationArea = All;
    Caption = ' ';
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(content)
        {
            repeater(Child)
            {
                field(Selected; Rec.Selected)
                {
                    ApplicationArea = All;
                }

                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Output Lot No."; Rec."Output Lot No.")
                {
                    ApplicationArea = All;
                }

                field("Under Delivery"; Rec."Under Delivery")
                {
                    ApplicationArea = All;
                }

                field("Cut Length"; Rec."Cut Length")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Over Delivery"; Rec."Over Delivery")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    // Host page sets Session Id filter
    procedure SetSession(SessionId: Guid)
    begin
        Rec.Reset();
        Rec.SetRange("Session Id", SessionId);
        CurrPage.Update(false);
    end;
}
