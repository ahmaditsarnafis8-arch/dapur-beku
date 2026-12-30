const crypto = require("crypto");

const GOBIZ_API_HOST = "https://api.gobiz.co.id";
const GOJEK_API_HOST = "https://api.gojekapi.com";
const TRANSACTIONS_URL = `${GOJEK_API_HOST}/merchant-analytics/v2/merchants/transactions`;
const DEFAULT_UA =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36";

function getCommonHeaders(customHeaders = {}) {
  return {
    Accept: "application/json, text/plain, */*",
    "Content-Type": "application/json",
    "accept-language": "id",
    "authentication-type": "go-id",
    "gojek-country-code": "ID",
    "gojek-timezone": "Asia/Jakarta",
    origin: "https://portal.gofoodmerchant.co.id",
    referer: "https://portal.gofoodmerchant.co.id/",
    "user-agent": DEFAULT_UA,
    "x-appid": "go-biz-web-dashboard",
    "x-appversion": "platform-v3.131.0-93e290ae",
    "x-deviceos": "Web",
    "x-phonemake": "Windows 10 64-bit",
    "x-phonemodel": "Chrome on Windows",
    "x-platform": "Web",
    "x-uniqueid": crypto.randomUUID(),
    "x-user-locale": "id-ID",
    "x-user-type": "merchant",
    ...customHeaders,
  };
}

function calculateCRC16(payload) {
  let crc = 0xffff;
  for (let i = 0; i < payload.length; i++) {
    crc ^= payload.charCodeAt(i) << 8;
    for (let j = 0; j < 8; j++) {
      if ((crc & 0x8000) !== 0) {
        crc = ((crc << 1) ^ 0x1021) & 0xffff;
      } else {
        crc = (crc << 1) & 0xffff;
      }
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, "0");
}

function generateDynamicQRIS(staticQRIS, amount) {
  const payloadRaw = String(staticQRIS || "").trim();
  const numAmount = parseInt(amount, 10);
  if (!payloadRaw || isNaN(numAmount) || numAmount <= 0) return null;

  const idx63 = payloadRaw.indexOf("6304");
  const payload = idx63 !== -1 ? payloadRaw.substring(0, idx63) : payloadRaw;

  const tags = [];
  let i = 0;
  while (i < payload.length) {
    const tag = payload.substring(i, i + 2);
    const length = parseInt(payload.substring(i + 2, i + 4), 10);
    if (isNaN(length)) break;
    const val = payload.substring(i + 4, i + 4 + length);
    tags.push({ tag, val });
    i += 4 + length;
  }

  const amountStr = numAmount.toString();
  const newTags = [];
  let hasTag54 = false;

  for (const item of tags) {
    if (item.tag === "01") {
      newTags.push({ tag: "01", val: "12" });
    } else if (item.tag === "54") {
      newTags.push({ tag: "54", val: amountStr });
      hasTag54 = true;
    } else if (item.tag === "58" && !hasTag54) {
      newTags.push({ tag: "54", val: amountStr });
      hasTag54 = true;
      newTags.push(item);
    } else {
      newTags.push(item);
    }
  }
  if (!hasTag54) {
    newTags.push({ tag: "54", val: amountStr });
  }

  let result = "";
  for (const item of newTags) {
    const lenStr = item.val.length.toString().padStart(2, "0");
    result += `${item.tag}${lenStr}${item.val}`;
  }
  result += "6304";
  const dynamicQRIS = result + calculateCRC16(result);

  return {
    nominal: numAmount,
    qrisString: dynamicQRIS,
    qrImageUrl: `https://api.qrserver.com/v1/create-qr-code/?size=400x400&data=${encodeURIComponent(
      dynamicQRIS
    )}`,
  };
}

async function refreshGopayToken(refreshToken) {
  if (!refreshToken) return null;
  const resp = await fetch(`${GOBIZ_API_HOST}/goid/token`, {
    method: "POST",
    headers: getCommonHeaders(),
    body: JSON.stringify({
      client_id: "go-biz-web-new",
      grant_type: "refresh_token",
      data: {
        refresh_token: refreshToken,
        phone_number: "",
        country_code: "62",
      },
    }),
  });
  if (!resp.ok) return null;
  const json = await resp.json();
  const data = json?.data || json || {};
  if (!data.access_token) return null;
  return {
    accessToken: data.access_token,
    refreshToken: data.refresh_token || refreshToken,
    expiresAt: Date.now() + (data.expires_in || 3600) * 1000,
  };
}

async function fetchGopayTransactions({ accessToken, merchantId = "" }) {
  const now = new Date();
  const startTimeISO = new Date(now.getTime() - 24 * 3600 * 1000).toISOString();
  const params = new URLSearchParams({
    from: "0",
    size: "25",
    statuses: "SETTLEMENT,CAPTURE",
    payment_types: "QRIS,GOPAY",
    start_time: startTimeISO,
    end_time: now.toISOString(),
    merchant_ids: merchantId,
  });

  const resp = await fetch(`${TRANSACTIONS_URL}?${params.toString()}`, {
    method: "GET",
    headers: getCommonHeaders({ Authorization: `Bearer ${accessToken}` }),
  });
  if (!resp.ok) return [];
  const json = await resp.json();
  const raw = json?.transactions || json?.data?.transactions || [];
  return raw.map((tx) => ({
    id: tx.id,
    amount: parseInt(tx.gross_amount || tx.real_gross_amount || 0, 10),
    time: tx.transaction_time || tx.settlement_time || "",
  }));
}

module.exports = {
  generateDynamicQRIS,
  refreshGopayToken,
  fetchGopayTransactions,
};
