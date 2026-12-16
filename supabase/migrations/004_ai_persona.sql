-- Dapur Beku — Preferensi Bahasa Bot per toko (ai_persona)
ALTER TABLE seller_settings
  ADD COLUMN IF NOT EXISTS ai_persona TEXT NOT NULL DEFAULT '';
