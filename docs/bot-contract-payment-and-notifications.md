# Kontrak Integrasi Bot WhatsApp: Metode Pembayaran & Notifikasi

Dokumen ini menjadi panduan implementasi di codebase **Bot WhatsApp AI** (di luar repo aplikasi Flutter ini) agar sinkron dengan skema dan trigger database pada migrasi `007_payment_methods.sql` dan `008_notifications.sql`.

---

## 1. Memilih Metode Pembayaran Sebelum Membuat Order

Sebelum melakukan `INSERT` ke tabel `orders`, bot **wajib** membaca pengaturan toko dari `seller_settings` (berdasarkan `id = seller_id::text`):

- `accept_cash` (`boolean`, default `true`)
- `accept_transfer` (`boolean`, default `true`)

Aturan percakapan bot:

1. **Jika `accept_cash = true` dan `accept_transfer = true`**:
   Bot **menanyakan terlebih dahulu** kepada pembeli ingin membayar melalui **Cash (bayar di tempat)** atau **Transfer** sebelum membuat order.
2. **Jika hanya `accept_cash = true` (`accept_transfer = false`)**:
   Bot **melewati pertanyaan** metode pembayaran dan langsung menetapkan `payment_method = 'cash'`.
3. **Jika hanya `accept_transfer = true` (`accept_cash = false`)**:
   Bot **melewati pertanyaan** metode pembayaran dan langsung menetapkan `payment_method = 'transfer'`.

*(Database memiliki constraint `CHECK (accept_cash OR accept_transfer)`, sehingga minimal salah satu metode selalu aktif.)*

---

## 2. Aturan Penulisan Tabel `orders` oleh Bot

Saat membuat order baru (`INSERT INTO orders`), bot:

- **Wajib** mengisi kolom `payment_method` dengan nilai `'cash'` atau `'transfer'`.
- **Dilarang** mengubah `payment_status` menjadi `'Lunas'` atau `'Bayar di Tempat'` sendiri (biarkan default `'Menunggu Bayar'`). Perubahan status pembayaran dan pemotongan stok ditangani secara atomik oleh trigger database.

---

## 3. Alur Pembayaran Cash (`payment_method = 'cash'`)

1. Bot melakukan `INSERT` ke `orders` dengan `payment_method = 'cash'` dan `payment_status = 'Menunggu Bayar'`.
2. Trigger DB `trg_orders_auto_accept_cash` (`AFTER INSERT`) secara otomatis:
   - Mengunci baris order (`FOR UPDATE`),
   - Memotong `available_stock` dan `booked_stock` per item,
   - Mengubah `payment_status` menjadi `'Bayar di Tempat'`.
3. Trigger DB `trg_orders_notifications` mencatat notifikasi `order_new` (saat INSERT) dan `order_accepted` (saat `payment_status` masuk ke `'Bayar di Tempat'`).
4. **Respons bot ke pembeli**: Informasikan bahwa pesanan telah diterima, sedang disiapkan, dan pembayaran dilakukan saat serah terima barang.
5. Saat penjual menandai order selesai (`fulfillment_status = 'Selesai'`), trigger DB `trg_orders_complete_cash` otomatis mengubah `payment_status` menjadi `'Lunas'` dan mencatat notifikasi `order_completed` (tanpa memicu `order_accepted` ulang).

---

## 4. Alur Pembayaran Transfer (`payment_method = 'transfer'`)

1. Bot melakukan `INSERT` ke `orders` dengan `payment_method = 'transfer'`. Trigger DB membuat notifikasi `order_new`.
2. **Respons bot ke pembeli**: Kirim instruksi pembayaran toko (`bank_name`, `bank_account_number`, `bank_account_holder`, `payment_instruction`, dan/atau QRIS dinamis dari `static_qris`).
3. Setelah pembeli mengirim bukti pembayaran (atau mutasi ShopeePay terdeteksi), bot mencatat/memperbarui baris di `hitl_approvals` (`approval_status = 'Pending'`) dengan `detected_amount` final (integer rupiah).
4. Trigger DB `trg_hitl_verify_transfer` (`AFTER INSERT OR UPDATE OF detected_amount` saat `approval_status = 'Pending'`) membandingkan `detected_amount` **persis** dengan `orders.total_amount` (sumber kebenaran mutlak, bukan `hitl_approvals.expected_amount`):
   - **Sama persis (`detected_amount = orders.total_amount` dan `> 0`)**:
     - Jika `seller_settings.transfer_auto_approve = true`: DB otomatis memotong stok, mengubah `orders.payment_status = 'Lunas'`, dan `hitl_approvals.approval_status = 'Approved'` (memicu notifikasi `order_accepted`).
     - Jika `seller_settings.transfer_auto_approve = false`: `approval_status` tetap `'Pending'` untuk disetujui manual oleh penjual di aplikasi.
   - **Kurang, lebih, atau tidak terbaca (`<= 0`)**:
     - DB otomatis mengubah `approval_status = 'Rejected'` dengan `reject_reason`:
       - `'Nominal kurang Rp X'`
       - `'Nominal lebih Rp X'`
       - `'Nominal tidak terbaca'`
     - DB sekaligus membuat notifikasi `payment_mismatch` pada `seller_notifications`.
5. **Pemantauan oleh bot**:
   Bot memantau `hitl_approvals` (`approval_status` dan `reject_reason`, via Realtime atau polling setelah insert/update):
   - Jika `'Approved'`: kabari pembeli bahwa pembayaran telah dikonfirmasi dan pesanan diproses.
   - Jika `'Rejected'`: kabari pembeli berdasarkan `reject_reason`, misalnya:
     `"Nominal kurang Rp X, mohon kirim bukti dengan total yang sesuai (Rp Y)."`
     (Pembeli harus mengirim bukti dengan total penuh; pembayaran bertahap/cicilan di luar cakupan.)
   - Catatan: jika order sudah `'Lunas'`, trigger DB akan mengabaikan update berikutnya dengan tenang tanpa melempar error ke bot.

---

## 5. Kontrak Notifikasi (`seller_notifications`)

- Bot **tidak** perlu menulis langsung ke `seller_notifications`. Seluruh event (`order_new`, `order_accepted`, `order_completed`, `payment_mismatch`) dihasilkan oleh trigger PostgreSQL.
- Payload kolom `data` (`jsonb`) hanya memuat `order_code`, `customer_name`, `total_amount`, `payment_method`, dan `reason` (khusus `payment_mismatch`), **tanpa nomor telepon pelanggan** untuk menjaga privasi notifikasi sistem.

---

## 6. Desain Opsional Tahap 2: Push Notification FCM (Saat Aplikasi Tertutup Penuh)

Saat ini notifikasi sistem menggunakan `flutter_local_notifications` ketika aplikasi berjalan di background. Untuk mendukung push notification saat aplikasi benar-benar tertutup (*terminated*), Tahap 2 dapat ditambahkan tanpa mengubah kontrak order:

1. **Tabel `device_tokens`**:
   - Kolom: `id uuid pk`, `seller_id uuid not null references auth.users on delete cascade`, `fcm_token text not null`, `platform text not null`, `updated_at timestamptz not null default now()`.
   - Unique index pada `(seller_id, fcm_token)`.
   - RLS aktif: `seller_id = auth.uid()` untuk `SELECT`, `INSERT`, `UPDATE`, `DELETE`.
2. **Database Webhook / Supabase Edge Function**:
   - Trigger webhook pada `INSERT` tabel `public.seller_notifications`.
   - Edge Function membaca token aktif milik `record.seller_id` dari `device_tokens`, merender judul/isi ringkas (tanpa nomor telepon pelanggan), lalu mengirim payload FCM (data + notification) ke Firebase Cloud Messaging HTTP v1 API.
   - Di aplikasi Flutter, inisialisasi `firebase_messaging` saat login untuk mendaftarkan token dan membersihkan token saat logout.
