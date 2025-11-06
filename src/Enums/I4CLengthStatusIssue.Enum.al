enum 50101 "I4C Length Status Issue"
{
    Extensible = false;
    Caption = 'Length Status Issue';

    value(0; Open)
    {
        Caption = 'Open';
    }

    value(1; Reserved)
    {
        Caption = 'Reserved';
    }

    value(2; "Reserved Ordered")
    {
        Caption = 'Reserved Ordered';
    }
    value(3; Shipped)
    {
        Caption = 'Shipped';
    }
    value(4; Sold)
    {
        Caption = 'Sold';
    }
}
