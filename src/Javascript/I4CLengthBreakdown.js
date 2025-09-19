window.SetData = function (data) {
    try {
        const container = document.getElementById('controlAddIn');
        container.innerHTML = '';

        const breakdown = JSON.parse(data); // [{Qty, Length, Unit}]

        if (!breakdown || breakdown.length === 0) {
            container.innerHTML = "<div class='empty'></div>";
            return;
        }

        let totalQty = 0;
        
        breakdown.forEach(item => {
            console.log(item.Qty, item.length);
            totalQty += (item.Qty*item.Length);
        });
        console.log(totalQty);
        // Main container
        const wrapper = document.createElement("div");
        wrapper.className = "collapsible";

        // Header
        const header = document.createElement("div");
        header.className = "collapsible-header expanded";
        header.innerHTML = `Total Qty: ${totalQty} <span class="arrow">▶</span>`;
        wrapper.appendChild(header);

        // Body
        const body = document.createElement("div");
        body.className = "collapsible-body";
        breakdown.forEach(b => {
            const row = document.createElement("tr");
            row.className = "length-row";

            const QtyLengthCol = document.createElement("td");
            QtyLengthCol.innerText = `${b.Qty} × ${b.Length}`;
            
            const UnitCol = document.createElement("td");
            UnitCol.innerText = `${b.Unit}`;

            row.appendChild(QtyLengthCol);
            row.appendChild(UnitCol);
            body.appendChild(row);
        });
        wrapper.appendChild(body);

        // Toggle expand/collapse
        header.addEventListener("click", () => {
            header.classList.toggle("expanded");
            body.style.display = body.style.display === "none" ? "block" : "none";
        });

        container.appendChild(wrapper);

    } catch (err) {
        container.innerHTML = "<div class='error'>Invalid data</div>";
    }
};







