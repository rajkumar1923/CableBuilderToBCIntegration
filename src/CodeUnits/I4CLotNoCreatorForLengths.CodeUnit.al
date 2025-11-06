codeunit 50113 "I4C Lot No Creator For Lengths"
{
    Subtype = Normal;

    procedure CreateTrackingLinesForLength(Length: Record "I4C Lengths"): Integer
    var
        SalesLine: Record "Sales Line";
        PurchaseLine: Record "Purchase Line";
        ProdOrderLine: Record "Prod. Order Line";
        TransferLine: Record "Transfer Line";
        CreateReservEntry: Codeunit "Create Reserv. Entry";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry";
        ReservStatus: Enum "Reservation Status";
        AssemblyHeader: Record "Assembly Header";
    begin
        TempReservEntry.Init();
        TempReservEntry."Entry No." := 1;
        TempReservEntry."Lot No." := Length."Lot No.";//use Serial No. for SN
        TempReservEntry.Quantity := Length."Length Actual";
        TempReservEntry."Expiration Date" := Today();
        TempReservEntry."Quantity (Base)" := Length.GetLengthActualInBaseUnits();

        TempReservEntry.Insert();

        case Length."Source Type" of
            Database::"Sales Line":
                begin
                    CreateTrackingLinesForSalesLine(
                                                SalesLine,
                                                Length,
                                                TempReservEntry,
                                                CreatedReservEntry);
                end;

            Database::"Purchase Line":
                begin
                    CreateTrackingLinesForPurchLine(
                                                PurchaseLine,
                                                Length,
                                                TempReservEntry,
                                                CreatedReservEntry);
                end;
            Database::"Prod. Order Line":
                begin
                    CreateTrackingLinesForProdOrderLine(
                                                ProdOrderLine,
                                                Length,
                                                TempReservEntry,
                                                CreatedReservEntry);
                end;
            Database::"Assembly Header":
                begin
                    CreateTrackingLinesForAssemblyHeader(
                                                AssemblyHeader,
                                                Length,
                                                TempReservEntry,
                                                CreatedReservEntry);
                end;
            Database::"Transfer Line":
                begin
                    CreateTrackingLinesForTransferLine(
                                                TransferLine,
                                                Length,
                                                TempReservEntry,
                                                CreatedReservEntry);
                end;
        end;

        exit(CreatedReservEntry."Entry No.");

    end;

    procedure CreateTrackingLinesForSalesLine(
        var
        SalesLine: Record "Sales Line";
        Length: Record "I4C Lengths";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry"
    ): Integer
    var
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        if SalesLine.GetBySystemId(Length."Source SystemId") then begin
            CreateReservEntry.SetDates(0D, TempReservEntry."Expiration Date");

            CreateReservEntry.CreateReservEntryFor(
                    Database::"Sales Line", SalesLine."Document Type".AsInteger(),
                    SalesLine."Document No.", '', 0, SalesLine."Line No.", SalesLine."Qty. per Unit of Measure",
                    TempReservEntry.Quantity, TempReservEntry."Quantity (Base)", TempReservEntry);

            CreateReservEntry.CreateEntry(
                    SalesLine."No.", SalesLine."Variant Code", SalesLine."Location Code", '', 0D, 0D, 0, ReservStatus::Surplus);

            CreateReservEntry.GetLastEntry(CreatedReservEntry);
        end;
    end;

    procedure CreateTrackingLinesForPurchLine(
        var
        PurchaseLine: Record "Purchase Line";
        Length: Record "I4C Lengths";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry"
    ): Integer
    var
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        if PurchaseLine.GetBySystemId(Length."Source SystemId") then begin
            CreateReservEntry.SetDates(0D, PurchaseLine."Expected Receipt Date");

            CreateReservEntry.CreateReservEntryFor(
                    Database::"Purchase Line", PurchaseLine."Document Type".AsInteger(),
                    PurchaseLine."Document No.", '', 0, PurchaseLine."Line No.", PurchaseLine."Qty. per Unit of Measure",
                    TempReservEntry.Quantity, TempReservEntry."Quantity (Base)", TempReservEntry);

            CreateReservEntry.CreateEntry(
                    PurchaseLine."No.", PurchaseLine."Variant Code", PurchaseLine."Location Code", '', PurchaseLine."Expected Receipt Date", 0D, 0, ReservStatus::Surplus);

            CreateReservEntry.GetLastEntry(CreatedReservEntry);
        end;
    end;

    procedure CreateTrackingLinesForProdOrderLine(
        var
        ProdOrderLine: Record "Prod. Order Line";
        Length: Record "I4C Lengths";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry"
    ): Integer
    var
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        if ProdOrderLine.GetBySystemId(Length."Source SystemId") then begin
            CreateReservEntry.SetDates(0D, ProdOrderLine."Due Date");

            CreateReservEntry.CreateReservEntryFor(
                    Database::"Prod. Order Line", ProdOrderLine.Status.AsInteger(),
                    ProdOrderLine."Prod. Order No.", '', ProdOrderLine."Line No.", 0,
                    ProdOrderLine."Qty. per Unit of Measure", TempReservEntry.Quantity, TempReservEntry."Quantity (Base)", TempReservEntry);

            // CreateReservEntry.CreateReservEntryFor(
            //         Database::"Purchase Line", PurchaseLine."Document Type".AsInteger(),
            //         PurchaseLine."Document No.", '', 0, PurchaseLine."Line No.", PurchaseLine."Qty. per Unit of Measure",
            //         TempReservEntry.Quantity, TempReservEntry.Quantity * PurchaseLine."Qty. per Unit of Measure", TempReservEntry);

            CreateReservEntry.CreateEntry(
                    ProdOrderLine."Item No.", ProdOrderLine."Variant Code", ProdOrderLine."Location Code",
                    '', ProdOrderLine."Due Date", 0D, 0, ReservStatus::Surplus);

            CreateReservEntry.GetLastEntry(CreatedReservEntry);
        end;
    end;


    procedure CreateTrackingLinesForAssemblyHeader(
        var
        AssemblyHeader: Record "Assembly Header";
        Length: Record "I4C Lengths";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry"
    ): Integer
    var
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        if AssemblyHeader.GetBySystemId(Length."Source SystemId") then begin
            CreateReservEntry.SetDates(0D, AssemblyHeader."Due Date");

            CreateReservEntry.CreateReservEntryFor(
                    Database::"Assembly Header", AssemblyHeader."Document Type".AsInteger(),
                    AssemblyHeader."No.", '', 0, 0, AssemblyHeader."Qty. per Unit of Measure",
                    TempReservEntry.Quantity, TempReservEntry."Quantity (Base)", TempReservEntry);

            CreateReservEntry.CreateEntry(
                    AssemblyHeader."Item No.", AssemblyHeader."Variant Code", AssemblyHeader."Location Code", '', AssemblyHeader."Due Date", 0D, 0, ReservStatus::Surplus);

            CreateReservEntry.GetLastEntry(CreatedReservEntry);
        end;
    end;

    procedure CreateTrackingLinesForTransferLine(
        var
        TransferLine: Record "Transfer Line";
        Length: Record "I4C Lengths";
        TempReservEntry: Record "Reservation Entry" temporary;
        CreatedReservEntry: Record "Reservation Entry"
    ): Integer
    var
        CreateReservEntry: Codeunit "Create Reserv. Entry";
    begin
        if TransferLine.GetBySystemId(Length."Source SystemId") then begin
            CreateReservEntry.SetDates(0D, TransferLine."Shipment Date");

            CreateReservEntry.CreateReservEntryFor(
                    Database::"Transfer Line", TransferLine.Status,
                    TransferLine."Document No.", '', TransferLine."Line No.", 0,
                    TransferLine."Qty. per Unit of Measure", TempReservEntry.Quantity, TempReservEntry."Quantity (Base)", TempReservEntry);

            CreateReservEntry.CreateEntry(
                    TransferLine."Item No.", TransferLine."Variant Code", TransferLine."Transfer-from Code",
                    '', TransferLine."Shipment Date", 0D, 0, ReservStatus::Surplus);

            CreateReservEntry.GetLastEntry(CreatedReservEntry);
        end;
    end;

    var
        ReservStatus: Enum "Reservation Status";

}