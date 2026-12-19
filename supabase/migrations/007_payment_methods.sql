-- ============================================================================
-- Dapur Beku — Migrasi 007: Metode Pembayaran Cash & Transfer + Validasi Persona
-- ============================================================================
-- Tujuan:
--   1. Menambahkan kolom `orders.payment_method` ('cash' | 'transfer', default 'transfer').
--   2. Menambahkan preferensi metode pembayaran pada `seller_settings`
--      (`accept_cash`, `accept_transfer`, `transfer_auto_approve`) + CHECK minimal 1 aktif.
--   3. Menambahkan batas panjang `ai_persona` <= 300 karakter (dengan memotong nilai lama).
--   4. Mengekstrak helper internal `_deduct_order_stock` (tidak bisa dipanggil klien).
--   5. Menambahkan trigger auto-accept order Cash saat INSERT & otomatis Lunas saat Selesai.
--   6. Menambahkan trigger verifikasi nominal Transfer pada `hitl_approvals` (D2)
--      termasuk pencatatan notifikasi `payment_mismatch` bila tabel notifikasi sudah ada.
--   7. Memperbarui RPC `approve_order_payment` dan `reject_order_payment` dengan
--      cek kepemilikan `seller_id = auth.uid()`, `SET search_path = public`, dan hak eksekusi.
--
-- Catatan Rollback:
--   - DROP TRIGGER IF EXISTS trg_hitl_verify_transfer ON public.hitl_approvals;
--   - DROP TRIGGER IF EXISTS trg_orders_complete_cash ON public.orders;
--   - DROP TRIGGER IF EXISTS trg_orders_auto_accept_cash ON public.orders;
--   - DROP FUNCTION IF EXISTS public._trg_hitl_verify_transfer();
--   - DROP FUNCTION IF EXISTS public._trg_orders_complete_cash();
--   - DROP FUNCTION IF EXISTS public._trg_orders_auto_accept_cash();
--   - DROP FUNCTION IF EXISTS public._deduct_order_stock(JSONB, UUID);
--   - Kembalikan fungsi `approve_order_payment` & `reject_order_payment` dari migrasi 002.
--   - ALTER TABLE public.seller_settings
--       DROP CONSTRAINT IF EXISTS seller_settings_payment_method_required,
--       DROP CONSTRAINT IF EXISTS seller_settings_ai_persona_max_len,
--       DROP COLUMN IF EXISTS transfer_auto_approve,
--       DROP COLUMN IF EXISTS accept_transfer,
--       DROP COLUMN IF EXISTS accept_cash;
--   - ALTER TABLE public.orders
--       DROP CONSTRAINT IF EXISTS orders_payment_method_check,
--       DROP COLUMN IF EXISTS payment_method;
-- ============================================================================

-- 1. Kolom payment_method pada tabel orders (order lama otomatis 'transfer')
ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'transfer';

ALTER TABLE public.orders
  DROP CONSTRAINT IF EXISTS orders_payment_method_check;
ALTER TABLE public.orders
  ADD CONSTRAINT orders_payment_method_check
  CHECK (payment_method IN ('cash', 'transfer'));

-- 2. Pengaturan metode pembayaran & batas panjang ai_persona pada seller_settings
ALTER TABLE public.seller_settings
  ADD COLUMN IF NOT EXISTS accept_cash BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS accept_transfer BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS transfer_auto_approve BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE public.seller_settings
  DROP CONSTRAINT IF EXISTS seller_settings_payment_method_required;
ALTER TABLE public.seller_settings
  ADD CONSTRAINT seller_settings_payment_method_required
  CHECK (accept_cash OR accept_transfer);

UPDATE public.seller_settings
   SET ai_persona = LEFT(ai_persona, 300)
 WHERE char_length(ai_persona) > 300;

ALTER TABLE public.seller_settings
  DROP CONSTRAINT IF EXISTS seller_settings_ai_persona_max_len;
ALTER TABLE public.seller_settings
  ADD CONSTRAINT seller_settings_ai_persona_max_len
  CHECK (char_length(ai_persona) <= 300);

-- 3. Helper internal pemotongan stok (hanya untuk trigger/RPC; tidak bisa dipanggil klien)
CREATE OR REPLACE FUNCTION public._deduct_order_stock(
  p_items JSONB,
  p_seller_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item JSONB;
  v_qty INTEGER;
BEGIN
  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' THEN
    RETURN;
  END IF;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items) LOOP
    v_qty := GREATEST(COALESCE((v_item->>'qty')::INTEGER, 0), 0);
    IF v_qty > 0 THEN
      UPDATE public.products
         SET available_stock = GREATEST(available_stock - v_qty, 0),
             booked_stock = GREATEST(booked_stock - v_qty, 0),
             updated_at = NOW()
       WHERE id = v_item->>'product_id'
         AND (p_seller_id IS NULL OR seller_id IS NULL OR seller_id = p_seller_id);
    END IF;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public._deduct_order_stock(JSONB, UUID) FROM PUBLIC, anon, authenticated;

-- 4. Trigger Cash: otomatis terima & potong stok saat order Cash dibuat (idempoten)
CREATE OR REPLACE FUNCTION public._trg_orders_auto_accept_cash()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
BEGIN
  IF NEW.payment_method <> 'cash' OR COALESCE(NEW.payment_status, '') = 'Dibatalkan' THEN
    RETURN NEW;
  END IF;

  SELECT * INTO v_order
    FROM public.orders
   WHERE id = NEW.id
   FOR UPDATE;

  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  -- Idempoten: jangan potong stok ulang jika status sudah diterima/lunas/batal
  IF v_order.payment_status IN ('Bayar di Tempat', 'Lunas', 'Dibatalkan') THEN
    RETURN NEW;
  END IF;

  PERFORM public._deduct_order_stock(v_order.items, v_order.seller_id);

  UPDATE public.orders
     SET payment_status = 'Bayar di Tempat'
   WHERE id = NEW.id;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public._trg_orders_auto_accept_cash() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_orders_auto_accept_cash ON public.orders;
CREATE TRIGGER trg_orders_auto_accept_cash
  AFTER INSERT ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public._trg_orders_auto_accept_cash();

-- 5. Trigger Cash Selesai: otomatis ubah 'Bayar di Tempat' -> 'Lunas' saat fulfillment 'Selesai'
CREATE OR REPLACE FUNCTION public._trg_orders_complete_cash()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.payment_method = 'cash'
     AND NEW.payment_status = 'Bayar di Tempat'
     AND NEW.fulfillment_status = 'Selesai'
     AND COALESCE(OLD.fulfillment_status, '') IS DISTINCT FROM 'Selesai' THEN
    NEW.payment_status := 'Lunas';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public._trg_orders_complete_cash() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_orders_complete_cash ON public.orders;
CREATE TRIGGER trg_orders_complete_cash
  BEFORE UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public._trg_orders_complete_cash();

-- 6. Trigger Transfer: verifikasi persis detected_amount vs orders.total_amount (D2)
CREATE OR REPLACE FUNCTION public._trg_hitl_verify_transfer()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
  v_detected INTEGER;
  v_total INTEGER;
  v_reason TEXT;
  v_auto_approve BOOLEAN := TRUE;
  v_notif_data JSONB;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.detected_amount IS NOT DISTINCT FROM NEW.detected_amount THEN
    RETURN NEW;
  END IF;

  SELECT * INTO v_order
    FROM public.orders
   WHERE id = NEW.order_id
   FOR UPDATE;

  IF NOT FOUND THEN
    RETURN NEW;
  END IF;

  IF v_order.payment_method <> 'transfer' THEN
    RETURN NEW;
  END IF;

  -- Tangani order yang sudah lunas/dibatalkan dengan tenang (jangan melempar error ke bot)
  IF v_order.payment_status IN ('Lunas', 'Dibatalkan') THEN
    RETURN NEW;
  END IF;

  v_detected := COALESCE(NEW.detected_amount, 0);
  v_total := COALESCE(v_order.total_amount, 0);

  IF v_detected <= 0 THEN
    v_reason := 'Nominal tidak terbaca';
  ELSIF v_detected < v_total THEN
    v_reason := 'Nominal kurang Rp ' ||
      replace(to_char(v_total - v_detected, 'FM999,999,999,990'), ',', '.');
  ELSIF v_detected > v_total THEN
    v_reason := 'Nominal lebih Rp ' ||
      replace(to_char(v_detected - v_total, 'FM999,999,999,990'), ',', '.');
  ELSE
    v_reason := NULL;
  END IF;

  IF v_reason IS NOT NULL THEN
    UPDATE public.hitl_approvals
       SET approval_status = 'Rejected',
           status_cocok = 'Tidak Cocok',
           reject_reason = v_reason
     WHERE id = NEW.id;

    IF v_order.seller_id IS NOT NULL
       AND to_regclass('public.seller_notifications') IS NOT NULL THEN
      v_notif_data := jsonb_build_object(
        'order_code', COALESCE(v_order.order_code, ''),
        'customer_name', COALESCE(v_order.customer_name, 'Pelanggan WA'),
        'total_amount', v_total,
        'payment_method', COALESCE(v_order.payment_method, 'transfer'),
        'reason', v_reason
      );
      EXECUTE
        'INSERT INTO public.seller_notifications (seller_id, type, order_id, data) VALUES ($1, $2, $3, $4)'
      USING v_order.seller_id, 'payment_mismatch', v_order.id, v_notif_data;
    END IF;

    RETURN NEW;
  END IF;

  -- Nominal persis sama: cek preferensi transfer_auto_approve milik penjual
  SELECT COALESCE(transfer_auto_approve, TRUE)
    INTO v_auto_approve
    FROM public.seller_settings
   WHERE id = v_order.seller_id::text;

  IF NOT FOUND THEN
    v_auto_approve := TRUE;
  END IF;

  IF v_auto_approve THEN
    PERFORM public._deduct_order_stock(v_order.items, v_order.seller_id);

    UPDATE public.orders
       SET payment_status = 'Lunas'
     WHERE id = v_order.id;

    UPDATE public.hitl_approvals
       SET approval_status = 'Approved',
           status_cocok = 'Cocok',
           reject_reason = ''
     WHERE id = NEW.id;
  ELSE
    UPDATE public.hitl_approvals
       SET status_cocok = 'Cocok'
     WHERE id = NEW.id
       AND status_cocok IS DISTINCT FROM 'Cocok';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public._trg_hitl_verify_transfer() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_hitl_verify_transfer ON public.hitl_approvals;
CREATE TRIGGER trg_hitl_verify_transfer
  AFTER INSERT OR UPDATE OF detected_amount ON public.hitl_approvals
  FOR EACH ROW
  WHEN (NEW.approval_status = 'Pending')
  EXECUTE FUNCTION public._trg_hitl_verify_transfer();

-- 7. Perbarui RPC approve_order_payment & reject_order_payment (cek kepemilikan + aturan D3)
CREATE OR REPLACE FUNCTION public.approve_order_payment(
  p_order_id UUID,
  p_approval_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  v_order public.orders%ROWTYPE;
  v_approval public.hitl_approvals%ROWTYPE;
  v_latest public.hitl_approvals%ROWTYPE;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  SELECT * INTO v_order
    FROM public.orders
   WHERE id = p_order_id
   FOR UPDATE;

  IF NOT FOUND OR v_order.seller_id IS DISTINCT FROM v_uid THEN
    RAISE EXCEPTION 'Order tidak ditemukan';
  END IF;

  IF v_order.payment_method = 'cash' THEN
    RAISE EXCEPTION 'Order cash disetujui otomatis';
  END IF;

  IF v_order.payment_status = 'Lunas' THEN
    RAISE EXCEPTION 'Order % sudah lunas', v_order.order_code;
  END IF;

  IF v_order.payment_status = 'Dibatalkan' THEN
    RAISE EXCEPTION 'Order % sudah dibatalkan', v_order.order_code;
  END IF;

  IF p_approval_id IS NOT NULL THEN
    SELECT * INTO v_approval
      FROM public.hitl_approvals
     WHERE id = p_approval_id
       AND order_id = p_order_id
       AND seller_id = v_uid
       AND approval_status = 'Pending'
     FOR UPDATE;
  ELSE
    SELECT * INTO v_approval
      FROM public.hitl_approvals
     WHERE order_id = p_order_id
       AND seller_id = v_uid
       AND approval_status = 'Pending'
     ORDER BY created_at DESC
     LIMIT 1
     FOR UPDATE;
  END IF;

  IF NOT FOUND THEN
    SELECT * INTO v_latest
      FROM public.hitl_approvals
     WHERE order_id = p_order_id
       AND seller_id = v_uid
     ORDER BY created_at DESC
     LIMIT 1;

    IF FOUND AND v_latest.approval_status = 'Rejected' THEN
      RAISE EXCEPTION 'Nominal tidak sesuai';
    END IF;

    RAISE EXCEPTION 'Belum ada bukti transfer';
  END IF;

  IF COALESCE(v_approval.detected_amount, 0) <= 0
     OR v_approval.detected_amount <> v_order.total_amount THEN
    RAISE EXCEPTION 'Nominal tidak sesuai';
  END IF;

  PERFORM public._deduct_order_stock(v_order.items, v_order.seller_id);

  UPDATE public.orders
     SET payment_status = 'Lunas'
   WHERE id = p_order_id;

  UPDATE public.hitl_approvals
     SET approval_status = 'Approved',
         status_cocok = 'Cocok',
         reject_reason = ''
   WHERE id = v_approval.id;
END;
$$;

REVOKE ALL ON FUNCTION public.approve_order_payment(UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.approve_order_payment(UUID, UUID) TO authenticated;

CREATE OR REPLACE FUNCTION public.reject_order_payment(
  p_approval_id UUID,
  p_reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  UPDATE public.hitl_approvals
     SET approval_status = 'Rejected',
         reject_reason = COALESCE(p_reason, '')
   WHERE id = p_approval_id
     AND seller_id = v_uid
     AND approval_status = 'Pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Antrean konfirmasi tidak ditemukan atau sudah diproses';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.reject_order_payment(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reject_order_payment(UUID, TEXT) TO authenticated;
