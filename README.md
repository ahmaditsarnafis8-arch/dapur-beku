# Dapur Beku — Aplikasi Penjual (Flutter + Supabase)

Aplikasi mobile penjual **Dapur Beku** yang terhubung secara real-time ke **Supabase (PostgreSQL + Realtime + Auth + Storage)** dan bekerja bersama **Bot WhatsApp AI** untuk pembeli.

## Fitur Utama
- **Login & Register Penjual** (`Supabase Auth` + `seller_profiles`: Nama Toko, Email, Password).
- **Beranda:** Ringkasan pendapatan, order masuk, perlu dikemas, antrean konfirmasi bukti transfer (HITL), stok perlu perhatian, jadwal kirim hari ini, dan saran restock.
- **Stok:** Pencarian, filter status (`Habis`, `Menipis`, `Aman`), tombol cepat `+`/`−` atomik (`adjust_product_stock`), popup aksi produk (edit nama/harga/stok secara atomik via `update_product`, kosongkan stok, hapus menu), serta tambah menu baru.
- **Rekap Order:** Filter status (`Dikemas`, `Siap Kirim`, `Selesai`), pratinjau foto bukti transfer, tombol `Approve` (potong stok & ubah status ke `Lunas` secara atomik via RPC `approve_order_payment`), dan tandai selesai.
- **Jadwal Kirim & Restock:** Jadwal pengiriman harian dan penerapan saran restock AI (`apply_restock_alert`).
- **Settings:** Tautkan nomor Bot WA dengan **Pairing Code 8 digit** real-time dari aplikasi, atur preferensi Agent AI, atur rekening pembayaran, riwayat penjualan bulanan, dan ubah password.

## Menjalankan Aplikasi
1. Salin `env.json.example` menjadi `env.json` dan isi `SUPABASE_URL` serta `SUPABASE_ANON_KEY` (file `env.json` diabaikan oleh Git).
2. Instal dependency:
   ```bash
   flutter pub get
   ```
3. Jalankan aplikasi:
   ```bash
   flutter run --dart-define-from-file=env.json
   ```

## Migrasi Database
Skrip migrasi SQL tersedia berurutan di folder `supabase/migrations/` (mulai dari `002_seller_app_support.sql` hingga `009_update_product.sql` untuk RPC edit produk atomik). Jalankan di Supabase SQL Editor sesuai kebutuhan.
