table 50110 "I4C Cable Parameters"
{
    DataClassification = CustomerContent;
    DataPerCompany = true;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }

        // CUTTING
        field(10; "Cutting Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No.";
        }
        field(12; "Cutting order creation"; Enum "I4C Cutting order creation")
        {
            Caption = 'Cutting Options';
            ToolTip = 'This field provides flexibility for the user to determine how the cutting order should be created.';
        }
    }

    keys
    {
        key(EntryNo; "Entry No.") { Clustered = true; }
    }

    procedure GetCompanyRecord(): Record "I4C Cable Parameters";
    var
        CableParamRec: Record "I4C Cable Parameters";
    begin
        if CableParamRec.FindLast() then
            exit(CableParamRec);

        Error(RecordsNotFound);
    end;

    procedure GetOrCreate(): Record "I4C Cable Parameters"
    var
        CableParamRec: Record "I4C Cable Parameters";
    begin
        if not CableParamRec.FindFirst() then begin
            CableParamRec.Init();
            CableParamRec.Insert(true); // allowed from code even if page blocks user insert
        end;
        exit(CableParamRec);
    end;

    var
        RecordsNotFound: Label 'No Records found in cable parameters table';
}
