tableextension 50102 "I4C Item Ext" extends Item
{
    fields
    {

        field(50101; "I4C Is Length Item"; Boolean)
        {
            Caption = 'Apply Length Control';
            ToolTip = 'Enable this option for items that require length-based tracking.';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }
        field(50102; "I4C Fixed Length"; Integer)
        {
            Caption = 'Fixed Length';
            ToolTip = ' ';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin

            end;
        }
        field(50103; "I4C Base Unit of Measure"; Integer)
        {
            Caption = 'Base Unit of Measure';
            ToolTip = ' ';
            DataClassification = CustomerContent;
            TableRelation = "Unit of Measure";
            trigger OnValidate()
            begin

            end;
        }
    }
}