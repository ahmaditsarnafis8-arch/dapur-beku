-- Dapur Beku — Opsional Auto-Cek Mutasi ShopeePay Merchant per toko
ALTER TABLE seller_settings
  ADD COLUMN IF NOT EXISTS shopeepay_token TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS shopeepay_store_id TEXT NOT NULL DEFAULT '';
