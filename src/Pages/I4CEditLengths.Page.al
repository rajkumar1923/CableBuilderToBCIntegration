page 50101 "I4C Edit Lengths"
{
    PageType = StandardDialog;
    Extensible = false;
    Caption = 'Edit Lengths';
    DeleteAllowed = false;
    InsertAllowed = false;


    layout
    {
        area(Content)
        {
            field(SkipReservedLengthsNote; SkipReservedLengthsNote)
            {
                StyleExpr = 'Strong';
                ApplicationArea = All;
                ShowCaption = false;

            }
            group("Edit")
            {
                ShowCaption = false;
                grid("Edit Length")
                {
                    field(EditLength; EditLength)
                    {
                        Caption = 'Length';
                        ApplicationArea = All;
                    }

                    field("Length"; Length)
                    {
                        Caption = 'Length';
                        Editable = EditLength;
                        ApplicationArea = All;
                        ShowCaption = false;
                    }
                }
            }

            group(Tolerance)
            {

            }
            grid("Tolerance Type")
            {

                field(EditTolerance; EditTolerance)
                {
                    Caption = 'Tolerance';
                    ApplicationArea = All;
                }

                field(ToleranceType; ToleranceType)
                {
                    Caption = 'Tolerance Type';
                    Editable = EditTolerance;
                    ApplicationArea = All;
                    ShowCaption = false;
                }
            }
            grid("Under Delivery")
            {
                //Visible = ShowToleranceValues();

                field(UnderDeliverySeperater; ' ')
                {
                    Caption = 'Under delivery';
                    ApplicationArea = All;
                    ShowCaption = true;
                }
                field(UnderDelivery; UnderDelivery)
                {
                    Editable = EditTolerance and (ToleranceType <> ToleranceType::Exact);
                    Caption = 'Under Delivery';
                    ApplicationArea = All;
                    ShowCaption = false;
                }
            }

            grid("Over Delivery")
            {
                //Visible = ShowToleranceValues();
                field(OverDeliverySeperater; ' ')
                {
                    Caption = 'Over delivery';
                    ApplicationArea = All;
                    ShowCaption = true;
                }

                field(OverDelivery; OverDelivery)
                {
                    Editable = EditTolerance and (ToleranceType <> ToleranceType::Exact);
                    Caption = 'Over Delivery';
                    ApplicationArea = All;
                    ShowCaption = false;
                }
            }
        }
    }


    procedure GetValues(
        var NewEditLength: Boolean;
        var NewLength: Decimal;
        var NewEditTolerance: Boolean;
        var NewToleranceType: Enum "I4C Tolerance Type";
        var NewUnderDeliver: Integer;
        var NewOverDelivery: Integer
    )
    begin
        NewEditLength := EditLength;
        NewLength := Length;
        NewEditTolerance := EditTolerance;
        NewToleranceType := ToleranceType;
        NewUnderDeliver := UnderDelivery;
        NewOverDelivery := OverDelivery;
    end;

    var
        EditLength: Boolean;
        Length: Decimal;
        EditTolerance: Boolean;

        ToleranceType: Enum "I4C Tolerance Type";
        UnderDelivery: Integer;
        OverDelivery: Integer;
        SkipReservedLengthsNote: Label 'Note: Reserved lengths will be skipped while modifying lengths';
}
