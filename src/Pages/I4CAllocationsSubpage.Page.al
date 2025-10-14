page 50135 "I4C Allocations Subpage"
{
    PageType = ListPart;
    SourceTable = "I4C Prod Components Allocation";
    ApplicationArea = All;
    Caption = 'Allocations';

    layout
    {
        area(content)
        {
            repeater(Alloc)
            {
                field("Component Item No."; Rec."Component Item No.") { ApplicationArea = All; }
                field("Prod. Order Component No."; Rec."Prod. Order Component No.") { ApplicationArea = All; }

                field("Location Code"; Rec."Location Code") { ApplicationArea = All; }

                field("Needed Qty. (Base)"; Rec.GetNeededQtyBase()) { ApplicationArea = All; Caption = 'Needed Qty. (Base)'; Editable = false; }
                field("Qty Allocated (Base)"; Rec."Qty Allocated (Base)") { ApplicationArea = All; }
                field("Supply Lot No."; Rec."Supply Lot No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(processing)
        {
            action(AddDraft)
            {
                Caption = 'Add Draft';
                trigger OnAction()
                var
                    AllocMgt: Codeunit "I4C Prod. Comp. Allocation Mgt";
                begin
                    // AllocMgt.PromptAndAddDraft(ProdOrderNo, ProdOrderLineNo, ProdOrderCompNo, CurrentLengthEntryNo);
                    // CurrPage.Update(false);
                end;
            }
        }
    }


    procedure SetContext(ProdOrderNoP: Code[20]; ProdOrderLineNoP: Integer; ProdOrderCompNoP: Integer)
    begin
        ProdOrderNo := ProdOrderNoP;
        ProdOrderLineNo := ProdOrderLineNoP;
        ProdOrderCompNo := ProdOrderCompNoP;
        // CurrentLengthEntryNo is set from parent when user selects length
        // If parent doesn't push selection, you can leave it 0 and show none.
    end;

    procedure SetCurrentLength(LengthEntryNo: Integer)
    begin
        CurrentLengthEntryNo := LengthEntryNo;
        ApplyFilter();
    end;

    procedure UnreserveSelected()
    var
        Sel: Record "I4C Prod Components Allocation";
        AllocMgt: Codeunit "I4C Prod. Comp. Allocation Mgt";
    begin
        CurrPage.SetSelectionFilter(Sel);
        if Sel.FindSet(true) then
            repeat
            // AllocMgt.UnreserveAllocation(Sel);
            until Sel.Next() = 0;
        CurrPage.Update(false);
    end;

    local procedure ApplyFilter()
    begin
        Rec.Reset();
        if ProdOrderNo <> '' then
            Rec.SetRange("Prod. Order No.", ProdOrderNo);
        if ProdOrderCompNo <> 0 then
            Rec.SetRange("Prod. Order Component No.", ProdOrderCompNo);
        if CurrentLengthEntryNo <> 0 then
            Rec.SetRange("Length Entry No.", CurrentLengthEntryNo);
    end;

    var
        ProdOrderNo: Code[20];
        ProdOrderLineNo: Integer;
        ProdOrderCompNo: Integer;
        CurrentLengthEntryNo: Integer;
}
