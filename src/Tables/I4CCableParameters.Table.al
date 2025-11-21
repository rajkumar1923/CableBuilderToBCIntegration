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
            ToolTip = 'In this field, the user can select an item from which the template will inherit or default its details.';
        }
        field(12; "Cutting order creation"; Enum "I4C Cutting order creation")
        {
            Caption = 'Cutting Options';
            ToolTip = 'Cutting Order Creation —  This ''field'' cutting process should be executed: Assembly Order: If selected, the cutting will be carried out through an Assembly Order. When a cutting action is triggered from the Length Reservation or Length Cutting ''page''—whether in a sales order or a transfer order—an Assembly Order will be automatically created. Production Order: If selected, the cutting process will be executed through a Released Production Order. When the cutting is triggered from the Length Reservation or Length Cutting ''page'' in a sales order or transfer order, a Released Production Order will be generated.';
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
