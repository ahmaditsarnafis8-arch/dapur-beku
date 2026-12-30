require("dotenv").config();

// Cegah proses Node.js crash akibat error internal Baileys (misal bad-request saat retry dekripsi)
process.on("unhandledRejection", (reason) => {
  console.error("[UnhandledRejection]", reason?.message || reason);
});
process.on("uncaughtException", (err) => {
  console.error("[UncaughtException]", err?.message || err);
});

const {
  default: makeWASocket,
  useMultiFileAuthState,
  DisconnectReason,
  fetchLatestBaileysVersion,
  downloadMediaMessage,
  Browsers,
} = require("@whiskeysockets/baileys");
const { GoogleGenAI } = require("@google/genai");
const { createClient } = require("@supabase/supabase-js");
const fs = require("fs");
const path = require("path");
const pino = require("pino");
const readline = require("readline");
const { generateReceiptInvoicePng } = require("./invoice");
const {
  generateDynamicQRIS,
  refreshGopayToken,
  fetchGopayTransactions,
} = require("./qris");

const GEMINI_API_KEY = process.env.GEMINI_API_KEY;
const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_KEY = process.env.SUPABASE_KEY;
const ORDER_EXPIRE_MINUTES = parseInt(process.env.ORDER_EXPIRE_MINUTES || "120", 10);

if (!GEMINI_API_KEY || !SUPABASE_URL || !SUPABASE_KEY) {
  console.error(
    "ERROR: Pastikan GEMINI_API_KEY, SUPABASE_URL, dan SUPABASE_KEY sudah diset di .env!"
  );
  process.exit(1);
}

const ai = new GoogleGenAI({ apiKey: GEMINI_API_KEY });
const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

// Simpan mapping nomor bersih -> JID WA terakhir (termasuk @lid) & socket aktif multi-sender
const jidCache = new Map();
const customerSocketCache = new Map(); // phone -> session_id
const activeSockets = new Map(); // session_id -> sock
const pairingInProgressMap = new Set();
const sentPaidInvoices = new Set(); // cegah kirim struk LUNAS dobel per order_id
let expireInterval = null;
let gopayMutationInterval = null;
let realtimeStarted = false;
let pairingChannel = null;

const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function sellerIdForSession(sessionId) {
  return UUID_RE.test(sessionId || "") ? sessionId : null;
}

function askQuestion(query) {
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
  });
  return new Promise((resolve) =>
    rl.question(query, (ans) => {
      rl.close();
      resolve(ans.trim());
    })
  );
}

function extractPhone(jid) {
  return jid.split("@")[0].split(":")[0].replace(/[^0-9]/g, "");
}

function getTodayDateWIB() {
  return new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Jakarta" });
}

function parseAiJson(rawText) {
  try {
    return JSON.parse(rawText);
  } catch {
    return { reply: rawText, order: null };
  }
}

async function getOrCreateChat(phone, pushName, sellerId = null) {
  const { data: existing } = await supabase
    .from("chats")
    .select("*")
    .eq("customer_phone", phone)
    .maybeSingle();

  if (existing) return existing;

  const newChat = {
    customer_phone: phone,
    customer_name: pushName || "Pelanggan WA",
    mode_ai: "Auto",
    chat_status: "Tanya Stok",
    last_message: "",
    unread_count: 0,
    ...(sellerId ? { seller_id: sellerId } : {}),
  };

  const { data: created, error } = await supabase
    .from("chats")
    .insert(newChat)
    .select()
    .single();

  if (error) {
    console.error("Gagal membuat chat di Supabase:", error.message);
    return newChat;
  }
  return created;
}

async function saveMessageAndUpdateChat(
  phone,
  sender,
  text,
  { isSentToWa = true, mediaUrl = null, incrementUnread = false, sellerId = null } = {}
) {
  await supabase.from("messages").insert({
    customer_phone: phone,
    sender,
    text,
    media_url: mediaUrl,
    is_sent_to_wa: isSentToWa,
    ...(sellerId ? { seller_id: sellerId } : {}),
  });

  const updates = {
    last_message: text,
    updated_at: new Date().toISOString(),
  };

  if (incrementUnread) {
    const { data: chatRow } = await supabase
      .from("chats")
      .select("unread_count")
      .eq("customer_phone", phone)
      .maybeSingle();
    updates.unread_count = (chatRow?.unread_count || 0) + 1;
  }

  await supabase.from("chats").update(updates).eq("customer_phone", phone);
}

async function getRecentChatHistory(phone, limit = 10) {
  const { data } = await supabase
    .from("messages")
    .select("sender, text")
    .eq("customer_phone", phone)
    .order("created_at", { ascending: false })
    .limit(limit);

  if (!data || data.length === 0) return [];

  return data
    .reverse()
    .filter((m) => m.text && m.text.trim() !== "")
    .map((m) => ({
      role: m.sender === "buyer" ? "user" : "model",
      parts: [{ text: m.text }],
    }));
}

async function fetchCatalogAndSettings(sessionId = "default") {
  const sellerId = sellerIdForSession(sessionId);
  let prodQuery = supabase.from("products").select("*").order("nama");
  if (sellerId) {
    prodQuery = prodQuery.eq("seller_id", sellerId);
  }

  const [{ data: products }, { data: settings }] = await Promise.all([
    prodQuery,
    supabase
      .from("seller_settings")
      .select("store_name, payment_instruction, ai_persona, static_qris")
      .eq("id", sellerId || "default_store")
      .maybeSingle(),
  ]);

  return {
    products: products || [],
    settings: settings || {},
  };
}

function buildSystemPrompt(products, settings) {
  const menuText = products
    .map((p) => {
      const ready = Math.max(0, (p.available_stock || 0) - (p.booked_stock || 0));
      return `- [${p.id}] ${p.nama}: Rp${p.harga.toLocaleString("id-ID")}/${p.satuan} | Stok siap jual: ${ready}`;
    })
    .join("\n");

  const storeName = settings?.store_name || "Dapur Beku";
  const paymentInfo = settings?.payment_instruction || "";
  const customPersona = (settings?.ai_persona || "").trim();
  const styleInstruction = customPersona
    ? `GAYA BAHASA WAJIB (diatur oleh pemilik toko):\n${customPersona}`
    : `Jawab chat pelanggan dengan ramah, singkat, dan jelas dalam bahasa Indonesia.`;
  const today = getTodayDateWIB();

  return (
    `Kamu adalah asisten customer service resmi ${storeName}.\n` +
    `Tanggal hari ini (WIB): ${today}.\n` +
    `${styleInstruction}\n\n` +
    `ATURAN MENJAWAB MENU & STOK:\n` +
    `1. Jika pelanggan bertanya secara umum (misalnya "ada apa aja?", "jual apa?", "stoknya ada apa aja?", atau "lihat menu"), sebutkan HANYA daftar nama menu dan harganya saja. JANGAN langsung menyebutkan angka sisa stok semua produk.\n` +
    `2. Baru sebutkan angka sisa stok jika pelanggan menanyakan stok produk tertentu (misalnya "dimsum sisa berapa?" atau "risol masih ready?"), dan jawab hanya untuk produk yang ditanyakan.\n` +
    `3. Gunakan HANYA data menu & stok terbaru berikut (jangan mengarang stok/harga):\n` +
    `${menuText || "(Belum ada data produk)"}\n\n` +
    (paymentInfo
      ? `Instruksi pembayaran jika pelanggan siap memesan:\n${paymentInfo}\n\n`
      : "") +
    `FORMAT OUTPUT JSON WAJIB:\n` +
    `Kembalikan JSON valid dengan struktur:\n` +
    `{\n` +
    `  "reply": "teks balasan untuk pelanggan",\n` +
    `  "order": null,\n` +
    `  "cancel_order_code": null\n` +
    `}\n` +
    `1. Isi "order" HANYA jika pelanggan sudah sepakat/fix memesan (menyebutkan item, jumlah, metode Ambil Sendiri/Diantar, dan jadwalnya). ` +
    `Jika masih tanya-tanya atau data belum lengkap, set "order": null dan tanyakan kekurangannya di "reply".\n` +
    `2. Isi "cancel_order_code" HANYA jika pelanggan jelas meminta membatalkan pesanan yang belum dibayar (isi kode pesanan seperti "DB-1234", atau "LATEST" jika tidak menyebut kode).\n` +
    `Jika "order" diisi, gunakan format:\n` +
    `{\n` +
    `  "delivery_method": "Ambil Sendiri" atau "Diantar",\n` +
    `  "delivery_notes": "alamat atau catatan jika ada, kosongkan jika tidak ada",\n` +
    `  "scheduled_date": "YYYY-MM-DD",\n` +
    `  "scheduled_time": "misal 16:00 WIB",\n` +
    `  "items": [{ "product_id": "id produk persis dari daftar di atas", "qty": 1 }]\n` +
    `}`
  );
}

async function checkAndCreateRestockAlert(product, newBooked, sellerId = null) {
  const remainingReady = (product.available_stock || 0) - newBooked;
  const minStock = product.min_stock ?? 3;
  if (remainingReady > minStock) return;

  const { data: existingAlert } = await supabase
    .from("restock_alerts")
    .select("id")
    .eq("product_id", product.id)
    .eq("is_resolved", false)
    .maybeSingle();

  if (existingAlert) return;

  const recommendedQty = Math.max(10, minStock * 3);
  await supabase.from("restock_alerts").insert({
    product_id: product.id,
    product_name: product.nama,
    current_available: product.available_stock || 0,
    min_stock: minStock,
    recommended_restock_qty: recommendedQty,
    ai_reason: `Stok siap jual ${product.nama} tersisa ${Math.max(0, remainingReady)} ${product.satuan} (batas aman ${minStock} ${product.satuan}). Segera restock minimal ${recommendedQty} ${product.satuan}.`,
    is_resolved: false,
    ...(sellerId ? { seller_id: sellerId } : {}),
  });
}

async function createOrderAndLockStock(phone, customerName, orderData, sellerId = null) {
  let prodQuery = supabase.from("products").select("*");
  if (sellerId) {
    prodQuery = prodQuery.eq("seller_id", sellerId);
  }
  const { data: latestProducts, error: prodErr } = await prodQuery;

  if (prodErr || !latestProducts) {
    return { ok: false, reason: "Gagal memeriksa stok terbaru di database." };
  }

  const productMap = new Map(latestProducts.map((p) => [p.id, p]));
  const orderItems = [];
  let totalAmount = 0;

  for (const reqItem of orderData.items) {
    const qty = parseInt(reqItem.qty, 10) || 0;
    const product = productMap.get(reqItem.product_id);
    if (!product || qty <= 0) {
      return { ok: false, reason: "Produk tidak ditemukan atau jumlah tidak valid." };
    }

    const readyStock = (product.available_stock || 0) - (product.booked_stock || 0);
    if (readyStock < qty) {
      return {
        ok: false,
        reason: `Maaf Kak, stok *${product.nama}* sisa ${Math.max(0, readyStock)} ${product.satuan} (tidak cukup untuk ${qty} ${product.satuan}).`,
      };
    }

    const subtotal = product.harga * qty;
    totalAmount += subtotal;
    orderItems.push({
      product_id: product.id,
      nama: product.nama,
      qty,
      harga_satuan: product.harga,
      subtotal,
      product,
    });
  }

  for (const item of orderItems) {
    const newBooked = (item.product.booked_stock || 0) + item.qty;
    const { error: lockErr } = await supabase
      .from("products")
      .update({
        booked_stock: newBooked,
        updated_at: new Date().toISOString(),
      })
      .eq("id", item.product_id);

    if (lockErr) {
      console.error("Gagal mengunci booked_stock:", lockErr.message);
      return { ok: false, reason: "Gagal mengunci stok sementara." };
    }

    await checkAndCreateRestockAlert(item.product, newBooked, sellerId);
  }

  const orderCode = `DB-${Date.now().toString().slice(-4)}`;
  const cleanItems = orderItems.map(({ product, ...rest }) => rest);

  const { error: orderErr } = await supabase.from("orders").insert({
    order_code: orderCode,
    customer_phone: phone,
    customer_name: customerName || "Pelanggan WA",
    items: cleanItems,
    total_amount: totalAmount,
    delivery_method: orderData.delivery_method || "Ambil Sendiri",
    delivery_notes: orderData.delivery_notes || "",
    scheduled_date: orderData.scheduled_date || getTodayDateWIB(),
    scheduled_time: orderData.scheduled_time || "Segera",
    payment_status: "Menunggu Bayar",
    fulfillment_status: "Diproses",
    ...(sellerId ? { seller_id: sellerId } : {}),
  });

  if (orderErr) {
    console.error("Gagal insert orders:", orderErr.message);
    return { ok: false, reason: "Gagal menyimpan draf pesanan." };
  }

  await supabase
    .from("chats")
    .update({
      chat_status: "Menunggu Bayar",
      updated_at: new Date().toISOString(),
    })
    .eq("customer_phone", phone);

  return {
    ok: true,
    orderCode,
    totalAmount,
    cleanItems,
    deliveryMethod: orderData.delivery_method || "Ambil Sendiri",
    deliveryNotes: orderData.delivery_notes || "",
    scheduledDate: orderData.scheduled_date || getTodayDateWIB(),
    scheduledTime: orderData.scheduled_time || "Segera",
  };
}

async function cancelPendingOrderAndReleaseStock(phone, orderCodeHint) {
  let query = supabase
    .from("orders")
    .select("*")
    .eq("customer_phone", phone)
    .eq("payment_status", "Menunggu Bayar")
    .order("created_at", { ascending: false })
    .limit(1);

  if (orderCodeHint && orderCodeHint !== "LATEST") {
    query = query.eq("order_code", orderCodeHint);
  }

  const { data: orders } = await query;
  const targetOrder = orders?.[0];
  if (!targetOrder) {
    return {
      ok: false,
      reason: "Tidak ditemukan pesanan berstatus Menunggu Bayar untuk dibatalkan.",
    };
  }

  // Kembalikan booked_stock tiap item
  for (const item of targetOrder.items || []) {
    const { data: prod } = await supabase
      .from("products")
      .select("booked_stock")
      .eq("id", item.product_id)
      .maybeSingle();

    if (prod) {
      const nextBooked = Math.max(0, (prod.booked_stock || 0) - (item.qty || 0));
      await supabase
        .from("products")
        .update({
          booked_stock: nextBooked,
          updated_at: new Date().toISOString(),
        })
        .eq("id", item.product_id);
    }
  }

  await supabase
    .from("orders")
    .update({
      payment_status: "Dibatalkan",
      fulfillment_status: "Dibatalkan",
    })
    .eq("id", targetOrder.id);

  await supabase
    .from("chats")
    .update({
      chat_status: "Selesai",
      updated_at: new Date().toISOString(),
    })
    .eq("customer_phone", phone);

  return { ok: true, orderCode: targetOrder.order_code };
}

async function sendPushNotificationToSeller(title, body, data = {}) {
  try {
    const { data: settings } = await supabase
      .from("seller_settings")
      .select("device_tokens")
      .eq("id", "default_store")
      .maybeSingle();

    const tokens = (settings?.device_tokens || []).filter(Boolean);
    if (tokens.length === 0) return;

    const expoTokens = tokens.filter(
      (t) => t.startsWith("ExponentPushToken[") || t.startsWith("ExpoPushToken[")
    );
    const fcmTokens = tokens.filter((t) => !expoTokens.includes(t));

    if (expoTokens.length > 0) {
      const messages = expoTokens.map((to) => ({
        to,
        sound: "default",
        title,
        body,
        data,
      }));
      await fetch("https://exp.host/--/api/v2/push/send", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(messages),
      });
    }

    if (fcmTokens.length > 0 && process.env.FCM_SERVER_KEY) {
      await fetch("https://fcm.googleapis.com/fcm/send", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `key=${process.env.FCM_SERVER_KEY}`,
        },
        body: JSON.stringify({
          registration_ids: fcmTokens,
          notification: { title, body },
          data,
        }),
      });
    }
  } catch (err) {
    console.error("Gagal kirim push notification:", err.message);
  }
}

async function checkGopayMutations() {
  try {
    const { data: sellers } = await supabase
      .from("seller_settings")
      .select(
        "id, gopay_merchant_id, gopay_access_token, gopay_refresh_token, gopay_token_expires_at"
      )
      .neq("gopay_access_token", "");

    if (!sellers || sellers.length === 0) return;

    for (const s of sellers) {
      let token = s.gopay_access_token;
      const expiresAt = Number(s.gopay_token_expires_at || 0);
      if (s.gopay_refresh_token && expiresAt > 0 && Date.now() >= expiresAt - 60000) {
        const refreshed = await refreshGopayToken(s.gopay_refresh_token);
        if (refreshed) {
          token = refreshed.accessToken;
          await supabase
            .from("seller_settings")
            .update({
              gopay_access_token: refreshed.accessToken,
              gopay_refresh_token: refreshed.refreshToken,
              gopay_token_expires_at: refreshed.expiresAt,
            })
            .eq("id", s.id);
        }
      }
      if (!token) continue;

      let orderQuery = supabase
        .from("orders")
        .select("*")
        .eq("payment_status", "Menunggu Bayar");
      if (UUID_RE.test(s.id)) {
        orderQuery = orderQuery.eq("seller_id", s.id);
      }
      const { data: pendingOrders } = await orderQuery;
      if (!pendingOrders || pendingOrders.length === 0) continue;

      const txs = await fetchGopayTransactions({
        accessToken: token,
        merchantId: s.gopay_merchant_id || "",
      });
      if (txs.length === 0) continue;

      for (const order of pendingOrders) {
        const orderTime = new Date(order.created_at).getTime();
        const match = txs.find(
          (tx) =>
            tx.amount === order.total_amount &&
            (!tx.time || new Date(tx.time).getTime() >= orderTime - 60000)
        );
        if (match) {
          const { error } = await supabase.rpc("approve_order_payment", {
            p_order_id: order.id,
          });
          if (!error) {
            console.log(
              `Mutasi GoPay cocok (${match.amount}) -> Order ${order.order_code} otomatis LUNAS!`
            );
          }
        }
      }
    }
  } catch (err) {
    console.error("Error cek mutasi GoPay:", err.message);
  }
}

async function expireUnpaidOrders() {
  const cutoff = new Date(
    Date.now() - ORDER_EXPIRE_MINUTES * 60 * 1000
  ).toISOString();

  const { data: unpaidOrders } = await supabase
    .from("orders")
    .select("*")
    .eq("payment_status", "Menunggu Bayar")
    .lt("created_at", cutoff);

  if (!unpaidOrders || unpaidOrders.length === 0) return;

  for (const order of unpaidOrders) {
    // Jangan batalkan jika ada bukti transfer yang masih Pending atau sudah Approved
    // (jika sebelumnya Rejected dan tidak kirim bukti ulang, tetap auto-expire!)
    const { data: approval } = await supabase
      .from("hitl_approvals")
      .select("id")
      .eq("order_id", order.id)
      .in("approval_status", ["Pending", "Approved"])
      .limit(1)
      .maybeSingle();

    if (approval) continue;

    const res = await cancelPendingOrderAndReleaseStock(
      order.customer_phone,
      order.order_code
    );

    if (res.ok) {
      const sock = getSocketForCustomer(order.customer_phone);
      if (!sock) continue;
      const targetJid =
        jidCache.get(order.customer_phone) ||
        `${order.customer_phone}@s.whatsapp.net`;
      const msgText = `Halo Kak, pesanan *${order.order_code}* otomatis dibatalkan karena melewati batas waktu pembayaran (${ORDER_EXPIRE_MINUTES} menit). Jika masih berminat, silakan pesan ulang ya Kak!`;
      try {
        await sock.sendMessage(targetJid, { text: msgText });
        await saveMessageAndUpdateChat(order.customer_phone, "ai", msgText, {
          isSentToWa: true,
        });
      } catch (err) {
        console.error("Gagal kirim notif auto-expire:", err.message);
      }
      console.log(`Order ${order.order_code} auto-expired & stok dikembalikan.`);
    }
  }
}

async function handleTransferProofImage(sock, msg, phone, chat, sellerId = null) {
  const senderJid = msg.key.remoteJid;
  const caption = msg.message.imageMessage?.caption || "";
  const mimeType = msg.message.imageMessage?.mimetype || "image/jpeg";

  let buffer;
  try {
    buffer = await downloadMediaMessage(msg, "buffer", {});
  } catch (err) {
    console.error("Gagal download gambar WA:", err.message);
    return;
  }

  const ext = mimeType.includes("png") ? "png" : "jpg";
  const fileName = `bukti_${phone}_${Date.now()}.${ext}`;
  let proofUrl = null;

  const { error: uploadErr } = await supabase.storage
    .from("transfer-proofs")
    .upload(fileName, buffer, { contentType: mimeType, upsert: true });

  if (uploadErr) {
    console.error("Gagal upload ke transfer-proofs:", uploadErr.message);
  } else {
    const { data: pub } = supabase.storage
      .from("transfer-proofs")
      .getPublicUrl(fileName);
    proofUrl = pub?.publicUrl || null;
  }

  await saveMessageAndUpdateChat(
    phone,
    "buyer",
    caption || "[Foto Bukti Transfer]",
    { isSentToWa: true, mediaUrl: proofUrl, incrementUnread: true }
  );

  if (chat.mode_ai === "Manual") return;

  // Cari order terbaru milik pembeli yang berstatus Menunggu Bayar
  const { data: pendingOrder } = await supabase
    .from("orders")
    .select("*")
    .eq("customer_phone", phone)
    .eq("payment_status", "Menunggu Bayar")
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (!pendingOrder) {
    const reply =
      "Terima kasih fotonya Kak! Tapi saat ini belum ada tagihan pesanan yang menunggu pembayaran atas nomor Kakak. Silakan konfirmasi pesanannya dulu ya.";
    await sock.sendMessage(senderJid, { text: reply }, { quoted: msg });
    await saveMessageAndUpdateChat(phone, "ai", reply, { isSentToWa: true });
    return;
  }

  let detectedAmount = 0;
  let aiNotes = "Menunggu pengecekan manual admin.";
  let statusCocok = "Nominal Kurang";

  try {
    const visionResp = await ai.models.generateContent({
      model: "gemini-3.5-flash-lite",
      contents: [
        {
          role: "user",
          parts: [
            {
              text:
                `Analisis gambar bukti transfer ini. Ekstrak nominal transfer dalam Rupiah (angka bulat saja, misal 50000). ` +
                `Kembalikan JSON: {"is_transfer_proof": true/false, "detected_amount": 0, "notes": "ringkasan singkat"}`,
            },
            {
              inlineData: {
                data: buffer.toString("base64"),
                mimeType,
              },
            },
          ],
        },
      ],
      config: { responseMimeType: "application/json" },
    });

    const parsed = parseAiJson(visionResp.text || "");
    detectedAmount = parseInt(parsed.detected_amount, 10) || 0;
    const expected = pendingOrder.total_amount || 0;

    if (detectedAmount >= expected && expected > 0) {
      statusCocok = "Cocok";
      aiNotes = `Terbaca Rp${detectedAmount.toLocaleString("id-ID")}, sesuai tagihan Rp${expected.toLocaleString("id-ID")}.`;
    } else {
      statusCocok = "Nominal Kurang";
      const diff = Math.max(0, expected - detectedAmount);
      aiNotes = `PERINGATAN: Terbaca Rp${detectedAmount.toLocaleString("id-ID")}, kurang Rp${diff.toLocaleString("id-ID")} dari tagihan Rp${expected.toLocaleString("id-ID")}.`;
    }
  } catch (err) {
    console.error("Error Gemini Vision:", err.message);
  }

  const itemsSummary = (pendingOrder.items || [])
    .map((i) => `${i.qty}x ${i.nama}`)
    .join(", ");

  await supabase.from("hitl_approvals").insert({
    order_id: pendingOrder.id,
    order_code: pendingOrder.order_code,
    customer_phone: phone,
    customer_name: pendingOrder.customer_name,
    items_summary: `${itemsSummary} (${pendingOrder.delivery_method} ${pendingOrder.scheduled_date}, ${pendingOrder.scheduled_time})`,
    expected_amount: pendingOrder.total_amount,
    detected_amount: detectedAmount,
    status_cocok: statusCocok,
    ai_notes: aiNotes,
    proof_image_url: proofUrl,
    approval_status: "Pending",
    ...(sellerId ? { seller_id: sellerId } : {}),
  });

  const reply =
    `Terima kasih Kak! Bukti transfer untuk pesanan *${pendingOrder.order_code}* sudah kami terima dan sedang dicek oleh admin ya.`;
  await sock.sendMessage(senderJid, { text: reply }, { quoted: msg });
  await saveMessageAndUpdateChat(phone, "ai", reply, { isSentToWa: true });

  await sendPushNotificationToSeller(
    `Bukti Transfer ${pendingOrder.order_code}`,
    `${pendingOrder.customer_name} • ${statusCocok} (Rp${detectedAmount.toLocaleString("id-ID")})`,
    { type: "hitl_approval", order_code: pendingOrder.order_code }
  );
}

async function sendPaidInvoiceForOrder(order) {
  if (!order || !order.id || sentPaidInvoices.has(order.id)) return;
  const sock = getSocketForCustomer(order.customer_phone);
  if (!sock) return;

  sentPaidInvoices.add(order.id);
  const targetJid =
    jidCache.get(order.customer_phone) ||
    `${order.customer_phone}@s.whatsapp.net`;

  try {
    const { data: settings } = await supabase
      .from("seller_settings")
      .select("store_name")
      .eq("id", order.seller_id || "default_store")
      .maybeSingle();

    const invoicePng = generateReceiptInvoicePng({
      storeName: settings?.store_name || "Dapur Beku",
      orderCode: order.order_code,
      customerName: order.customer_name,
      deliveryMethod: order.delivery_method,
      deliveryNotes: order.delivery_notes,
      scheduledDate: order.scheduled_date,
      scheduledTime: order.scheduled_time,
      items: order.items || [],
      totalAmount: order.total_amount,
      isPaid: true,
    });

    const confirmText = `Pembayaran pesanan *${order.order_code}* sudah dikonfirmasi *LUNAS*! Pesanan sedang kami proses sesuai jadwal ya Kak.`;
    await sock.sendMessage(targetJid, {
      image: invoicePng,
      caption: confirmText,
    });
    await saveMessageAndUpdateChat(order.customer_phone, "ai", confirmText, {
      isSentToWa: true,
      sellerId: order.seller_id || null,
    });
    console.log(`Struk LUNAS terkirim ke ${order.customer_phone}`);
  } catch (err) {
    sentPaidInvoices.delete(order.id);
    console.error("Gagal kirim struk LUNAS:", err.message);
  }
}

function subscribeHitlApprovals() {
  supabase
    .channel("wa-bot-hitl")
    .on(
      "postgres_changes",
      {
        event: "UPDATE",
        schema: "public",
        table: "hitl_approvals",
      },
      async (payload) => {
        const approval = payload.new;
        const prevStatus = payload.old?.approval_status;
        if (!approval || approval.approval_status === prevStatus) return;

        const sock = getSocketForCustomer(approval.customer_phone);
        if (!sock) return;
        const targetJid =
          jidCache.get(approval.customer_phone) ||
          `${approval.customer_phone}@s.whatsapp.net`;

        if (approval.approval_status === "Approved") {
          const { data: order } = await supabase
            .from("orders")
            .select("*")
            .eq("id", approval.order_id)
            .maybeSingle();
          if (order) await sendPaidInvoiceForOrder(order);
        } else if (approval.approval_status === "Rejected") {
          const reason = approval.reject_reason
            ? ` Alasan: ${approval.reject_reason}`
            : "";
          const rejectText = `Maaf Kak, bukti transfer untuk pesanan *${approval.order_code}* belum dapat dikonfirmasi.${reason} Silakan kirim ulang bukti yang sesuai ya.`;
          try {
            await sock.sendMessage(targetJid, { text: rejectText });
            await saveMessageAndUpdateChat(
              approval.customer_phone,
              "ai",
              rejectText,
              { isSentToWa: true, sellerId: approval.seller_id || null }
            );
          } catch (err) {
            console.error("Gagal kirim info penolakan:", err.message);
          }
        }
      }
    )
    .subscribe((status) => {
      console.log("Status Supabase Realtime (HITL):", status);
    });
}

function subscribeOrderStatusUpdates() {
  supabase
    .channel("wa-bot-orders")
    .on(
      "postgres_changes",
      {
        event: "UPDATE",
        schema: "public",
        table: "orders",
      },
      async (payload) => {
        const order = payload.new;
        if (!order) return;

        // Jika payment_status berubah menjadi Lunas (termasuk Approve langsung dari Tab Order), kirim struk LUNAS
        if (order.payment_status === "Lunas" && !sentPaidInvoices.has(order.id)) {
          await sendPaidInvoiceForOrder(order);
        }

        const prevStatus = payload.old?.fulfillment_status;
        if (order.fulfillment_status === prevStatus) return;

        const statusMap = {
          "Siap Kirim": `Kabar baik Kak! Pesanan *${order.order_code}* sudah *Siap Kirim* / siap diambil sesuai jadwal (${order.scheduled_date}, ${order.scheduled_time}).`,
          Dikirim: `Pesanan *${order.order_code}* sedang dalam perjalanan diantar kurir ya Kak!`,
          Selesai: `Pesanan *${order.order_code}* sudah *Selesai*. Terima kasih sudah berbelanja di Dapur Beku Kak!`,
        };

        const notifText = statusMap[order.fulfillment_status];
        if (!notifText) return;

        const sock = getSocketForCustomer(order.customer_phone);
        if (!sock) return;
        const targetJid =
          jidCache.get(order.customer_phone) ||
          `${order.customer_phone}@s.whatsapp.net`;

        try {
          await sock.sendMessage(targetJid, { text: notifText });
          await saveMessageAndUpdateChat(order.customer_phone, "ai", notifText, {
            isSentToWa: true,
            sellerId: order.seller_id || null,
          });
          console.log(
            `Notif status '${order.fulfillment_status}' terkirim ke ${order.customer_phone}`
          );
        } catch (err) {
          console.error("Gagal kirim notif status order:", err.message);
        }
      }
    )
    .subscribe((status) => {
      console.log("Status Supabase Realtime (orders):", status);
    });
}

function subscribeManualSellerMessages() {
  supabase
    .channel("wa-bot-outgoing")
    .on(
      "postgres_changes",
      {
        event: "INSERT",
        schema: "public",
        table: "messages",
        filter: "sender=eq.seller_manual",
      },
      async (payload) => {
        const msg = payload.new;
        if (!msg || msg.is_sent_to_wa) return;

          const sock = getSocketForCustomer(msg.customer_phone);
        if (!sock) return;
        const targetJid =
          jidCache.get(msg.customer_phone) || `${msg.customer_phone}@s.whatsapp.net`;

        try {
          await sock.sendMessage(targetJid, { text: msg.text });
          await supabase
            .from("messages")
            .update({ is_sent_to_wa: true })
            .eq("id", msg.id);
          console.log(`Pesan manual terkirim ke ${msg.customer_phone}: ${msg.text}`);
        } catch (err) {
          console.error("Gagal kirim pesan manual ke WA:", err.message);
        }
      }
    )
    .subscribe((status) => {
      console.log("Status Supabase Realtime (outgoing):", status);
    });
}

function getSocketForCustomer(phone) {
  const sid = customerSocketCache.get(phone);
  if (sid && activeSockets.has(sid)) return activeSockets.get(sid);
  const first = activeSockets.values().next();
  return first.done ? null : first.value;
}

async function updateSessionState(sessionId, fields) {
  const sellerId = sellerIdForSession(sessionId);
  try {
    await supabase.from("wa_sessions").upsert({
      session_id: sessionId,
      ...(sellerId ? { seller_id: sellerId } : {}),
      ...fields,
      updated_at: new Date().toISOString(),
    });
    await supabase
      .from("seller_settings")
      .update({ ...fields, updated_at: new Date().toISOString() })
      .eq("id", sellerId || "default_store");
  } catch (err) {
    console.error(`Gagal update wa_status (${sessionId}):`, err.message);
  }
}

async function triggerPairingCodeForSession(sock, sessionId, rawPhone) {
  if (pairingInProgressMap.has(sessionId) || sock.authState.creds.registered) return;
  const phoneNumber = String(rawPhone || "").replace(/[^0-9]/g, "");
  if (!phoneNumber) return;

  pairingInProgressMap.add(sessionId);
  try {
    const code = await sock.requestPairingCode(phoneNumber);
    console.log(`\n==========================================`);
    console.log(`[${sessionId}] KODE PAIRING WHATSAPP:`, code);
    console.log("Buka WA di HP -> Perangkat Tertaut -> Tautkan dengan nomor telepon");
    console.log(`==========================================\n`);
    await updateSessionState(sessionId, {
      wa_phone: phoneNumber,
      wa_pairing_code: code,
      wa_status: "pairing",
    });
  } catch (err) {
    console.error(`[${sessionId}] Gagal membuat pairing code:`, err.message);
    pairingInProgressMap.delete(sessionId);
    await updateSessionState(sessionId, { wa_status: "disconnected", wa_pairing_code: "" });
  }
}

function subscribeMultiSessionPairing() {
  if (pairingChannel) {
    supabase.removeChannel(pairingChannel);
  }
  pairingChannel = supabase
    .channel("wa-bot-multi-pairing")
    .on(
      "postgres_changes",
      { event: "*", schema: "public", table: "wa_sessions" },
      async (payload) => {
        const s = payload.new;
        if (!s || !s.session_id) return;
        const sid = s.session_id;

        if (s.wa_status === "pairing" && s.wa_phone && !s.wa_pairing_code) {
          if (!activeSockets.has(sid)) {
            await startSession(sid, s.wa_phone);
          } else {
            const sock = activeSockets.get(sid);
            if (!sock.authState.creds.registered) {
              await triggerPairingCodeForSession(sock, sid, s.wa_phone);
            }
          }
        } else if (s.wa_status === "disconnect_requested" && activeSockets.has(sid)) {
          console.log(`[${sid}] Permintaan logout WA dari aplikasi...`);
          await activeSockets.get(sid).logout().catch(() => {});
        }
      }
    )
    .on(
      "postgres_changes",
      {
        event: "UPDATE",
        schema: "public",
        table: "seller_settings",
        filter: "id=eq.default_store",
      },
      async (payload) => {
        const s = payload.new;
        if (!s) return;
        const sock = activeSockets.get("default");
        if (
          s.wa_status === "pairing" &&
          s.wa_phone &&
          !s.wa_pairing_code &&
          sock &&
          !sock.authState.creds.registered
        ) {
          await triggerPairingCodeForSession(sock, "default", s.wa_phone);
        } else if (s.wa_status === "disconnect_requested" && sock?.authState.creds.registered) {
          await sock.logout().catch(() => {});
        }
      }
    )
    .subscribe();
}

async function startSession(sessionId = "default", initialPhone = null) {
  const sessionDir =
    sessionId === "default"
      ? "auth_info_baileys"
      : path.join("sessions", sessionId);

  const { state, saveCreds } = await useMultiFileAuthState(sessionDir);
  const { version } = await fetchLatestBaileysVersion();

  const sock = makeWASocket({
    version,
    logger: pino({ level: "silent" }),
    auth: state,
    printQRInTerminal: false,
    browser: Browsers.ubuntu("Chrome"),
  });

  activeSockets.set(sessionId, sock);

  if (!sock.authState.creds.registered) {
    await updateSessionState(sessionId, { wa_status: "disconnected", wa_pairing_code: "" });
    const phoneToPair = initialPhone || (sessionId === "default" ? process.env.WA_PHONE_NUMBER : null);
    if (phoneToPair) {
      setTimeout(() => triggerPairingCodeForSession(sock, sessionId, phoneToPair), 3000);
    } else {
      console.log(`[${sessionId}] Menunggu nomor WA dari aplikasi...`);
    }
  }

  sock.ev.on("creds.update", saveCreds);

  sock.ev.on("connection.update", (update) => {
    const { connection, lastDisconnect } = update;
    if (connection === "close") {
      pairingInProgressMap.delete(sessionId);
      const statusCode = lastDisconnect?.error?.output?.statusCode;
      const isLoggedOut = statusCode === DisconnectReason.loggedOut;

      if (isLoggedOut) {
        console.log(`[${sessionId}] Sesi WA terputus / logout (401). Menghapus ${sessionDir}...`);
        fs.rmSync(sessionDir, { recursive: true, force: true });
        activeSockets.delete(sessionId);
        updateSessionState(sessionId, { wa_status: "disconnected", wa_pairing_code: "" });
        if (sessionId === "default") {
          setTimeout(() => startSession("default"), 2000);
        }
      } else {
        console.log(`[${sessionId}] Koneksi terputus sementara, mencoba reconnect...`);
        setTimeout(() => startSession(sessionId), 3000);
      }
    } else if (connection === "open") {
      pairingInProgressMap.delete(sessionId);
      console.log(`[${sessionId}] Bot DapurBeku berhasil terhubung ke WhatsApp & Supabase!`);
      updateSessionState(sessionId, { wa_status: "connected", wa_pairing_code: "" });
      if (!realtimeStarted) {
        realtimeStarted = true;
        subscribeManualSellerMessages();
        subscribeHitlApprovals();
        subscribeOrderStatusUpdates();
      }
      if (expireInterval) clearInterval(expireInterval);
      expireInterval = setInterval(() => expireUnpaidOrders(), 5 * 60 * 1000);
      if (gopayMutationInterval) clearInterval(gopayMutationInterval);
      gopayMutationInterval = setInterval(() => checkGopayMutations(), 45 * 1000);
    }
  });

  sock.ev.on("messages.upsert", async ({ messages, type }) => {
    if (type !== "notify") return;

    for (const msg of messages) {
      if (!msg.message || msg.key.fromMe) continue;

      const senderJid = msg.key.remoteJid;
      if (
        !senderJid ||
        senderJid.endsWith("@g.us") ||
        senderJid === "status@broadcast" ||
        senderJid.endsWith("@newsletter")
      ) {
        continue;
      }

      const phone = extractPhone(senderJid);
      const sellerId = sellerIdForSession(sessionId);
      jidCache.set(phone, senderJid);
      customerSocketCache.set(phone, sessionId);
      const chat = await getOrCreateChat(phone, msg.pushName, sellerId);

      if (msg.message.imageMessage) {
        console.log(`[${sessionId}] Gambar masuk dari ${phone} (${senderJid})`);
        await handleTransferProofImage(sock, msg, phone, chat, sellerId);
        continue;
      }

      const isAudio = Boolean(msg.message.audioMessage);
      let audioPart = null;
      let text =
        msg.message.conversation ||
        msg.message.extendedTextMessage?.text ||
        "";

      if (isAudio) {
        try {
          const audioBuf = await downloadMediaMessage(msg, "buffer", {});
          const audioMime = (
            msg.message.audioMessage?.mimetype || "audio/ogg"
          ).split(";")[0];
          audioPart = {
            inlineData: {
              data: audioBuf.toString("base64"),
              mimeType: audioMime,
            },
          };
          text = "[Pesan Suara]";
        } catch (err) {
          console.error("Gagal download voice note:", err.message);
          continue;
        }
      }

      if (!text) continue;

      console.log(`Pesan masuk dari ${phone} (${senderJid}): ${text}`);
      await saveMessageAndUpdateChat(phone, "buyer", text, {
        isSentToWa: true,
        incrementUnread: true,
      });

      if (chat.mode_ai === "Manual") {
        console.log(`Mode Manual aktif untuk ${phone}, AI tidak membalas.`);
        await sendPushNotificationToSeller(
          `Pesan Baru (${chat.customer_name || phone})`,
          text,
          { type: "manual_chat", customer_phone: phone }
        );
        continue;
      }

      try {
        await sock.sendPresenceUpdate("composing", senderJid);
        const [{ products, settings }, history] = await Promise.all([
          fetchCatalogAndSettings(sessionId),
          getRecentChatHistory(phone, 10),
        ]);
        const systemPrompt = buildSystemPrompt(products, settings);
        let contents =
          history.length > 0 ? history : [{ role: "user", parts: [{ text }] }];

        if (audioPart) {
          contents = [
            ...contents.slice(0, -1),
            {
              role: "user",
              parts: [
                {
                  text: "Dengarkan pesan suara pelanggan ini lalu jawab sesuai instruksi sistem.",
                },
                audioPart,
              ],
            },
          ];
        }

        const response = await ai.models.generateContent({
          model: "gemini-3.5-flash-lite",
          contents,
          config: {
            systemInstruction: systemPrompt,
            responseMimeType: "application/json",
          },
        });

        const parsed = parseAiJson(response.text || "");
        let reply =
          parsed.reply || "Maaf, saya sedang tidak bisa membalas.";

        if (parsed.cancel_order_code) {
          const cancelRes = await cancelPendingOrderAndReleaseStock(
            phone,
            parsed.cancel_order_code
          );
          if (cancelRes.ok) {
            reply = `Pesanan *${cancelRes.orderCode}* sudah dibatalkan dan stoknya kami kembalikan ya Kak.`;
            console.log(`Order ${cancelRes.orderCode} dibatalkan oleh ${phone}`);
          } else {
            reply = cancelRes.reason;
          }
        }

        let orderResult = null;
        if (
          parsed.order &&
          Array.isArray(parsed.order.items) &&
          parsed.order.items.length > 0
        ) {
          orderResult = await createOrderAndLockStock(
            phone,
            chat.customer_name || msg.pushName,
            parsed.order,
            sellerId
          );

          if (orderResult.ok) {
            reply += `\n\nKode Pesanan: *${orderResult.orderCode}*\nTotal: *Rp${orderResult.totalAmount.toLocaleString("id-ID")}*`;
            console.log(
              `Order ${orderResult.orderCode} dibuat & booked_stock dikunci untuk ${phone}`
            );
          } else {
            reply = orderResult.reason;
          }
        }

        await sock.sendMessage(senderJid, { text: reply }, { quoted: msg });
        await saveMessageAndUpdateChat(phone, "ai", reply, { isSentToWa: true });

        // Kirim gambar invoice struk jika order berhasil dibuat
        if (orderResult && orderResult.ok) {
          try {
            const invoicePng = generateReceiptInvoicePng({
              storeName: settings?.store_name || "Dapur Beku",
              orderCode: orderResult.orderCode,
              customerName: chat.customer_name || msg.pushName,
              deliveryMethod: orderResult.deliveryMethod,
              deliveryNotes: orderResult.deliveryNotes,
              scheduledDate: orderResult.scheduledDate,
              scheduledTime: orderResult.scheduledTime,
              items: orderResult.cleanItems,
              totalAmount: orderResult.totalAmount,
            });
            await sock.sendMessage(senderJid, {
              image: invoicePng,
              caption: `Struk Pesanan *${orderResult.orderCode}* — Dapur Beku`,
            });

            // Kirim QRIS Dinamis jika toko mengatur static_qris (Transfer manual tetap tersedia)
            if (settings?.static_qris) {
              const qrisData = generateDynamicQRIS(
                settings.static_qris,
                orderResult.totalAmount
              );
              if (qrisData) {
                await sock.sendMessage(senderJid, {
                  image: { url: qrisData.qrImageUrl },
                  caption: `QRIS Pembayaran *${orderResult.orderCode}*\nNominal pas: *Rp${orderResult.totalAmount.toLocaleString("id-ID")}*\n\nBisa scan QRIS di atas atau transfer manual ke rekening toko ya Kak.`,
                });
              }
            }
            await sendPushNotificationToSeller(
              `Order Baru ${orderResult.orderCode}`,
              `${chat.customer_name || phone} • Rp${orderResult.totalAmount.toLocaleString("id-ID")}`,
              { type: "new_order", order_code: orderResult.orderCode }
            );
          } catch (invErr) {
            console.error("Gagal membuat/kirim invoice PNG:", invErr.message);
          }
        }
      } catch (err) {
        console.error("Error Gemini:", err);
        await sock.sendMessage(
          senderJid,
          { text: "Maaf, sistem sedang sibuk. Coba lagi sebentar ya." },
          { quoted: msg }
        );
      } finally {
        await sock.sendPresenceUpdate("paused", senderJid).catch(() => {});
      }
    }
  });
}

async function startAllSessions() {
  subscribeMultiSessionPairing();
  await startSession("default");

  if (fs.existsSync("sessions")) {
    const dirs = fs
      .readdirSync("sessions", { withFileTypes: true })
      .filter((d) => d.isDirectory())
      .map((d) => d.name);

    for (const sid of dirs) {
      await startSession(sid);
    }
  }
}

startAllSessions();
