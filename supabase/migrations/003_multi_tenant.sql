-- Dapur Beku — Migrasi Multi-Tenant (Isolasi data per toko / seller_id)
-- Aman dijalankan berulang (idempotent).

-- 1. Tambah kolom seller_id pada tabel operasional
ALTER TABLE products ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE hitl_approvals ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE restock_alerts ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE wa_sessions ADD COLUMN IF NOT EXISTS seller_id UUID REFERENCES auth.users(id) ON DELETE CASCADE;

-- Index untuk query cepat per toko
CREATE INDEX IF NOT EXISTS idx_products_seller ON products(seller_id);
CREATE INDEX IF NOT EXISTS idx_orders_seller ON orders(seller_id);
CREATE INDEX IF NOT EXISTS idx_hitl_seller ON hitl_approvals(seller_id);
CREATE INDEX IF NOT EXISTS idx_restock_seller ON restock_alerts(seller_id);
CREATE INDEX IF NOT EXISTS idx_chats_seller ON chats(seller_id);
CREATE INDEX IF NOT EXISTS idx_messages_seller ON messages(seller_id);

-- 2. Pastikan setiap akun penjual yang sudah terdaftar punya baris seller_settings sendiri
INSERT INTO seller_settings (id, store_name, payment_instruction)
SELECT
  p.id::text,
  COALESCE(NULLIF(TRIM(p.store_name), ''), 'Dapur Beku'),
  'Silakan transfer lalu kirim foto bukti transfer ke chat ini ya Kak.'
FROM seller_profiles p
ON CONFLICT (id) DO NOTHING;

-- 3. Update trigger register agar otomatis membuat seller_profiles + seller_settings per toko
CREATE OR REPLACE FUNCTION public.handle_new_seller()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_store_name TEXT;
BEGIN
  v_store_name := COALESCE(NULLIF(TRIM(NEW.raw_user_meta_data->>'store_name'), ''), 'Dapur Beku');

  INSERT INTO public.seller_profiles (id, store_name, email)
  VALUES (NEW.id, v_store_name, NEW.email)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.seller_settings (id, store_name, payment_instruction)
  VALUES (
    NEW.id::text,
    v_store_name,
    'Silakan transfer lalu kirim foto bukti transfer ke chat ini ya Kak.'
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_seller ON auth.users;
CREATE TRIGGER on_auth_user_created_seller
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_seller();
