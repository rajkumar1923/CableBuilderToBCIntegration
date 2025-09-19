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
    }
}