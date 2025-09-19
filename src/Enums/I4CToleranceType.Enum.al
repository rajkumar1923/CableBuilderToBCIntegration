enum 50100 "I4C Tolerance Type"
{
    Extensible = true;
    Caption = 'Tolerance Type';

    value(0; Exact)
    {
        Caption = 'Exact';
    }

    value(1; "Min/Max")
    {
        Caption = 'Min/Max';
    }

    value(2; Percentage)
    {
        Caption = 'Percentage';
    }
}
