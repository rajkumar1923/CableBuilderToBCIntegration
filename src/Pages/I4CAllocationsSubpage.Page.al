page 50135 "I4C Allocations Subpage"
{
    PageType = ListPart;
    SourceTable = "I4C Prod Components Allocation";
    ApplicationArea = All;
    Caption = 'Allocations';
    PopulateAllFields = true;

    layout
    {
        area(content)
        {
            repeater(Alloc)
            {
                field("Component Item No."; Rec."Component Item No.")
                {
                    ApplicationArea = All;


                    trigger OnLookup(var Text: Text): Boolean
                    var
                        ItemRec: Record Item;
                        ProdComp: Record "Prod. Order Component";
                        prodOrderLine: Record "Prod. Order Line";
                        ItemList: Page "Item List";
                        Lengths: Record "I4C Lengths";
                        FilterTxt: Text;
                    begin
                        // Validate prerequisites

                        // Collect allowed item numbers from Prod. Order Component
                        if Lengths.get(Rec."Length Entry No.") then begin

                            ProdComp.SetRange(Status, ProdComp.Status::Released);
                            ProdComp.SetRange("Prod. Order No.", Lengths."Source ID");
                            ProdComp.SetRange("Prod. Order Line No.", Lengths."Source Prod. Order Line");
                        end;


                        if ProdComp.FindSet() then begin
                            repeat
                                if FilterTxt = '' then
                                    FilterTxt := ProdComp."Item No."
                                else
                                    FilterTxt += '|' + ProdComp."Item No.";
                            until ProdComp.Next() = 0;

                            // Apply filter to Item table
                            ItemRec.SetFilter("No.", FilterTxt);

                            // Open the Item List page as the lookup
                            ItemList.SetTableView(ItemRec);
                            ItemList.LookupMode(true);

                            if ItemList.RunModal() = ACTION::LookupOK then begin
                                ItemList.GetRecord(ItemRec);
                                Text := ItemRec."No.";
                            end;

                            exit(true); // handled custom lookup
                        end else
                            Error('No components found for Production Order %1, Line %2.',
                                Rec."Prod. Order No.", Rec."Prod. Order Line No.");
                    end;

                    trigger OnValidate()
                    var
                        ProdComp: Record "Prod. Order Component";
                        Lengths: Record "I4C Lengths";
                    begin

                        Lengths.Get(Rec."Length Entry No.");
                        ProdComp.SetRange(Status, ProdComp.Status::Released);
                        ProdComp.SetRange("Prod. Order No.", Lengths."Source ID");
                        ProdComp.SetRange("Item No.", Rec."Component Item No.");

                        if ProdComp.FindSet() then
                            repeat
                                Rec."Prod. Order Component No." := ProdComp."Line No.";
                            until ProdComp.Next() = 0;
                        Rec."Prod. Order No." := Lengths."Source ID";
                        Rec."Prod. Order Line No." := Lengths."Source Prod. Order Line";
                        CurrPage.Update(true);


                    end;

                    trigger OnAfterLookup(Selected: RecordRef)
                    var
                        Lengths: Record "I4C Lengths";
                    begin
                        Lengths.get(Rec."Length Entry No.");
                    end;

                }

                field("Prod. Order Component No."; Rec."Prod. Order Component No.")
                {
                    ApplicationArea = All;
                }

                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                }

                field("Needed Qty. (Base)"; Rec.GetNeededQtyBase())
                {
                    ApplicationArea = All;
                    Caption = 'Needed Qty. (Base)';
                    Editable = false;
                }
                field("Qty Allocated (Base)"; Rec."Qty Allocated (Base)")
                {
                    ApplicationArea = All;
                }
                field("Supply Lot No."; Rec."Supply Lot No.")
                {
                    ApplicationArea = All;
                }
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

                    ;
                end;
            }
        }
    }


    procedure SetContext(ProdOrderNoP: Code[20]; ProdOrderLineNoP: Integer; LengthEntryNo: Integer)
    begin
        ProdOrderNo := ProdOrderNoP;
        ProdOrderLineNo := ProdOrderLineNoP;
        // ProdOrderCompNo := ProdOrderCompNoP;
        CurrentLengthEntryNo := LengthEntryNo;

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

    local procedure GetContextLengthEntryNo(): Integer
    var
        filterTxt: Text;
        entryNo: Integer;
    begin
        // Comes from: SubPageLink = "Length Entry No." = FIELD("Entry No.")
        filterTxt := Rec.GetFilter("Length Entry No.");
        if filterTxt = '' then
            Error('No Length context. Open Allocations via a Length.');

        // If user multi-selects lengths, take the first
        if StrPos(filterTxt, '|') > 0 then
            filterTxt := SelectStr(1, filterTxt);

        // Handle simple cases (exact value)
        if not Evaluate(entryNo, filterTxt) then
            Error('Unsupported Length filter: %1', filterTxt);

        exit(entryNo);
    end;

    var
        ProdOrderNo: Code[20];
        ProdOrderLineNo: Integer;
        ProdOrderCompNo: Integer;
        CurrentLengthEntryNo: Integer;
}
