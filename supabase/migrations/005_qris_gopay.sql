-- Dapur Beku — QRIS Dinamis & Mutasi GoPay Merchant (opsional per toko)
ALTER TABLE seller_settings
  ADD COLUMN IF NOT EXISTS static_qris TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS gopay_merchant_id TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS gopay_access_token TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS gopay_refresh_token TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS gopay_token_expires_at BIGINT NOT NULL DEFAULT 0;
