-- Dapur Beku — Metode pembayaran (Cash / Transfer) pada tabel orders
ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'Transfer';
