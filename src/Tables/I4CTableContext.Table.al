table 50118 "I4C Table Context"
{
    Caption = 'Table Context';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Table No."; Integer)
        {
            Caption = 'Table No.';
            DataClassification = SystemMetadata;
        }

        field(2; "System ID"; Guid)
        {
            Caption = 'System ID';
            DataClassification = SystemMetadata;
        }

        field(3; "Created At"; DateTime)
        {
            Caption = 'Created At';
            DataClassification = SystemMetadata;
        }

        field(4; "Created By"; Code[50])
        {
            Caption = 'Created By';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Table No.", "System ID")
        {
            Clustered = true;
        }
    }

    procedure Create(Reference: Variant)
    var
        RecRef: RecordRef;
        RefTable: Record "I4C Table Context";
    begin
        RecRef.GetTable(Reference);

        RefTable.Init();
        RefTable."Table No." := RecRef.Number;
        RefTable."System ID" := RecRef.Field(RecRef.SystemIdNo).Value;
        RefTable.Insert();
    end;

    procedure Delete(Reference: Variant)
    var
        RecRef: RecordRef;
        RefTable: Record "I4C Table Context";
        SystemId: Guid;
    begin
        RecRef.GetTable(Reference);
        SystemId := RecRef.Field(RecRef.SystemIdNo).Value;

        if Rec.Get(RecRef.Number, SystemId) then
            Rec.Delete();
    end;

    procedure Exist(Reference: Variant): Boolean
    var
        RecRef: RecordRef;
        RefTable: Record "I4C Table Context";
    begin
        RecRef.GetTable(Reference);
        SystemId := RecRef.Field(RecRef.SystemIdNo).Value;

        if Rec.Get(RecRef.Number, SystemId) then
            exit(true);

        exit(false);
    end;
}
