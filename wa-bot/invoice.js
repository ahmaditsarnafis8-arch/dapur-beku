const { Resvg } = require("@resvg/resvg-js");

function escapeXml(str) {
  return String(str || "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

function formatRupiah(num) {
  return "Rp " + Number(num || 0).toLocaleString("id-ID");
}

function generateReceiptInvoicePng({
  storeName = "Dapur Beku",
  orderCode,
  customerName,
  deliveryMethod,
  deliveryNotes,
  scheduledDate,
  scheduledTime,
  items = [],
  totalAmount = 0,
  isPaid = false,
}) {
  const width = 560;
  const paddingX = 36;
  const itemRowHeight = 46;
  const baseHeight = 460;
  const notesHeight = deliveryNotes ? 26 : 0;
  const height = baseHeight + items.length * itemRowHeight + notesHeight;

  let y = 0;

  // Header Frost-Navy
  const headerHeight = 132;
  y = headerHeight + 28;

  const metaRows = [
    { label: "Kode Order", value: orderCode },
    { label: "Pelanggan", value: customerName || "Pelanggan WA" },
    { label: "Metode", value: deliveryMethod || "Ambil Sendiri" },
    { label: "Jadwal", value: `${scheduledDate} • ${scheduledTime}` },
  ];
  if (deliveryNotes) {
    metaRows.push({ label: "Catatan", value: deliveryNotes.slice(0, 42) });
  }

  let metaSvg = "";
  for (const row of metaRows) {
    metaSvg += `
      <text x="${paddingX}" y="${y}" font-family="sans-serif" font-size="14" fill="#43474F">${escapeXml(row.label)}</text>
      <text x="${width - paddingX}" y="${y}" font-family="sans-serif" font-size="14" font-weight="600" fill="#1A1C1F" text-anchor="end">${escapeXml(row.value)}</text>
    `;
    y += 26;
  }

  // Garis putus-putus
  y += 8;
  const divider1Y = y;
  y += 28;

  // Header kolom item
  const itemsHeaderSvg = `
    <text x="${paddingX}" y="${y}" font-family="sans-serif" font-size="12" font-weight="700" fill="#737780" letter-spacing="0.8">RINCIAN PESANAN</text>
    <text x="${width - paddingX}" y="${y}" font-family="sans-serif" font-size="12" font-weight="700" fill="#737780" text-anchor="end" letter-spacing="0.8">SUBTOTAL</text>
  `;
  y += 24;

  let itemsSvg = "";
  for (const item of items) {
    itemsSvg += `
      <text x="${paddingX}" y="${y}" font-family="sans-serif" font-size="15" font-weight="600" fill="#1A1C1F">${escapeXml(item.nama)}</text>
      <text x="${paddingX}" y="${y + 18}" font-family="monospace" font-size="13" fill="#43474F">${item.qty} x ${escapeXml(formatRupiah(item.harga_satuan))}</text>
      <text x="${width - paddingX}" y="${y + 8}" font-family="monospace" font-size="15" font-weight="700" fill="#1A1C1F" text-anchor="end">${escapeXml(formatRupiah(item.subtotal))}</text>
    `;
    y += itemRowHeight;
  }

  // Garis putus-putus kedua
  y += 6;
  const divider2Y = y;
  y += 34;

  // Total box
  const totalSvg = `
    <rect x="${paddingX - 8}" y="${y - 24}" width="${width - (paddingX - 8) * 2}" height="54" rx="10" fill="#E5F2FF"/>
    <text x="${paddingX + 8}" y="${y + 9}" font-family="sans-serif" font-size="16" font-weight="700" fill="#00274E">TOTAL TAGIHAN</text>
    <text x="${width - paddingX - 8}" y="${y + 10}" font-family="monospace" font-size="20" font-weight="700" fill="#00274E" text-anchor="end">${escapeXml(formatRupiah(totalAmount))}</text>
  `;
  y += 58;

  // Footer
  const footerLine1 = isPaid
    ? "Pembayaran telah dikonfirmasi! Pesanan Anda sedang"
    : "Silakan lakukan transfer lalu kirim foto bukti transfer";
  const footerLine2 = isPaid
    ? "kami proses sesuai jadwal. Terima kasih banyak Kak!"
    : "ke chat WhatsApp ini ya Kak. Terima kasih!";
  const footerSvg = `
    <text x="${width / 2}" y="${y}" font-family="sans-serif" font-size="13" fill="#43474F" text-anchor="middle">${footerLine1}</text>
    <text x="${width / 2}" y="${y + 18}" font-family="sans-serif" font-size="13" fill="#43474F" text-anchor="middle">${footerLine2}</text>
  `;

  const badgeBg = isPaid ? "#DCFCE7" : "#FEF3C7";
  const badgeColor = isPaid ? "#15803D" : "#B45309";
  const badgeText = isPaid ? "LUNAS" : "MENUNGGU BAYAR";
  const badgeWidth = isPaid ? 90 : 142;

  // Gigi struk bagian bawah
  let teethPath = `M 0 ${height - 14} `;
  const toothW = 20;
  for (let x = 0; x < width; x += toothW) {
    teethPath += `L ${x + toothW / 2} ${height} L ${x + toothW} ${height - 14} `;
  }
  teethPath += `L ${width} ${height} L 0 ${height} Z`;

  const svg = `
  <svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
    <rect width="${width}" height="${height}" fill="#FFFFFF" rx="16"/>
    <rect width="${width}" height="${headerHeight}" fill="#00274E" rx="16"/>
    <rect y="${headerHeight - 20}" width="${width}" height="20" fill="#00274E"/>

    <!-- Header Text -->
    <text x="${paddingX}" y="50" font-family="sans-serif" font-size="24" font-weight="700" fill="#FFFFFF">${escapeXml(storeName.toUpperCase())}</text>
    <text x="${paddingX}" y="74" font-family="sans-serif" font-size="13" fill="#D4E3FF">Struk Pemesanan Resmi • Frozen Food</text>

    <!-- Status Badge -->
    <rect x="${paddingX}" y="90" width="${badgeWidth}" height="26" rx="13" fill="${badgeBg}"/>
    <text x="${paddingX + badgeWidth / 2}" y="107" font-family="sans-serif" font-size="12" font-weight="700" fill="${badgeColor}" text-anchor="middle">${badgeText}</text>

    <!-- Order Code Top Right -->
    <text x="${width - paddingX}" y="54" font-family="monospace" font-size="18" font-weight="700" fill="#89CEFF" text-anchor="end">${escapeXml(orderCode)}</text>

    ${metaSvg}

    <line x1="${paddingX}" y1="${divider1Y}" x2="${width - paddingX}" y2="${divider1Y}" stroke="#C3C6D0" stroke-width="1.5" stroke-dasharray="6,5"/>
    ${itemsHeaderSvg}
    ${itemsSvg}
    <line x1="${paddingX}" y1="${divider2Y}" x2="${width - paddingX}" y2="${divider2Y}" stroke="#C3C6D0" stroke-width="1.5" stroke-dasharray="6,5"/>

    ${totalSvg}
    ${footerSvg}

    <path d="${teethPath}" fill="#EEEDF2"/>
  </svg>`;

  const resvg = new Resvg(svg, {
    fitTo: { mode: "width", value: 840 },
    font: { loadSystemFonts: true },
  });
  return resvg.render().asPng();
}

module.exports = { generateReceiptInvoicePng };
