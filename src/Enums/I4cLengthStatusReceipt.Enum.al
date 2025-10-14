enum 50102 "I4C Length Status Receipt"
{
    Extensible = false;
    Caption = 'Length Status Receipt';

    // Add values based on your receipt process
    value(0; Open)
    {
        Caption = 'Open';
    }

    value(1; Received)
    {
        Caption = 'Received';
    }
}
