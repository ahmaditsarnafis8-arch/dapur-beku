-- Dapur Beku — dukungan aplikasi penjual (Flutter)
-- Aman dijalankan berulang (idempotent).

-- 1. Preferensi toko & rekening di seller_settings
ALTER TABLE seller_settings
  ADD COLUMN IF NOT EXISTS ai_mode TEXT NOT NULL DEFAULT 'Otomatis',
  ADD COLUMN IF NOT EXISTS daily_order_limit INTEGER NOT NULL DEFAULT 10,
  ADD COLUMN IF NOT EXISTS stock_alert_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS over_order_alert_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS bank_name TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS bank_account_number TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS bank_account_holder TEXT NOT NULL DEFAULT '';

-- 2. Profil penjual otomatis dibuat saat register (Supabase Auth)
CREATE OR REPLACE FUNCTION public.handle_new_seller()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.seller_profiles (id, store_name, email)
  VALUES (
    NEW.id,
    COALESCE(NULLIF(TRIM(NEW.raw_user_meta_data->>'store_name'), ''), 'Dapur Beku'),
    NEW.email
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_seller ON auth.users;
CREATE TRIGGER on_auth_user_created_seller
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_seller();

-- 3. Approve pembayaran (HITL "Terima") — atomik dengan row lock
CREATE OR REPLACE FUNCTION public.approve_order_payment(
  p_order_id UUID,
  p_approval_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
  v_order orders%ROWTYPE;
  v_item JSONB;
  v_qty INTEGER;
BEGIN
  SELECT * INTO v_order FROM orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order tidak ditemukan';
  END IF;
  IF v_order.payment_status = 'Lunas' THEN
    RAISE EXCEPTION 'Order % sudah lunas', v_order.order_code;
  END IF;
  IF v_order.payment_status = 'Dibatalkan' THEN
    RAISE EXCEPTION 'Order % sudah dibatalkan', v_order.order_code;
  END IF;

  FOR v_item IN SELECT * FROM jsonb_array_elements(v_order.items) LOOP
    v_qty := COALESCE((v_item->>'qty')::INTEGER, 0);
    UPDATE products
       SET available_stock = GREATEST(available_stock - v_qty, 0),
           booked_stock = GREATEST(booked_stock - v_qty, 0),
           updated_at = NOW()
     WHERE id = v_item->>'product_id';
  END LOOP;

  UPDATE orders SET payment_status = 'Lunas' WHERE id = p_order_id;

  IF p_approval_id IS NOT NULL THEN
    UPDATE hitl_approvals
       SET approval_status = 'Approved'
     WHERE id = p_approval_id AND approval_status = 'Pending';
  END IF;
END;
$$;

-- 4. Tolak bukti transfer (HITL "Tolak")
CREATE OR REPLACE FUNCTION public.reject_order_payment(
  p_approval_id UUID,
  p_reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
  UPDATE hitl_approvals
     SET approval_status = 'Rejected',
         reject_reason = COALESCE(p_reason, '')
   WHERE id = p_approval_id AND approval_status = 'Pending';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Antrean konfirmasi tidak ditemukan atau sudah diproses';
  END IF;
END;
$$;

-- 5. Tombol +/- di Tab Stok (tidak boleh di bawah stok yang sedang dipesan)
CREATE OR REPLACE FUNCTION public.adjust_product_stock(
  p_product_id TEXT,
  p_delta INTEGER
)
RETURNS products
LANGUAGE plpgsql
AS $$
DECLARE
  v_product products%ROWTYPE;
BEGIN
  UPDATE products
     SET available_stock = available_stock + p_delta,
         updated_at = NOW()
   WHERE id = p_product_id
     AND available_stock + p_delta >= booked_stock
  RETURNING * INTO v_product;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Stok tidak boleh kurang dari jumlah yang sedang dipesan pembeli';
  END IF;

  IF v_product.available_stock - v_product.booked_stock > v_product.min_stock THEN
    UPDATE restock_alerts
       SET is_resolved = TRUE
     WHERE product_id = p_product_id AND is_resolved = FALSE;
  END IF;

  RETURN v_product;
END;
$$;

-- 6. Terapkan saran restock (tambah stok sesuai rekomendasi + tandai selesai)
CREATE OR REPLACE FUNCTION public.apply_restock_alert(p_alert_id UUID)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
  v_alert restock_alerts%ROWTYPE;
BEGIN
  SELECT * INTO v_alert
    FROM restock_alerts
   WHERE id = p_alert_id AND is_resolved = FALSE
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Catatan restock sudah selesai';
  END IF;

  UPDATE products
     SET available_stock = available_stock + v_alert.recommended_restock_qty,
         updated_at = NOW()
   WHERE id = v_alert.product_id;

  UPDATE restock_alerts SET is_resolved = TRUE WHERE id = p_alert_id;
END;
$$;
