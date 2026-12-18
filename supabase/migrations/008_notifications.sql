-- ============================================================================
-- Dapur Beku — Migrasi 008: Notifikasi Penjual & Realtime
-- ============================================================================
-- Tujuan:
--   1. Membuat tabel `seller_notifications` untuk menyimpan notifikasi per penjual.
--   2. Mengaktifkan RLS (hanya SELECT milik sendiri; tidak ada INSERT/DELETE dari klien).
--   3. Menyediakan RPC `mark_notifications_read(p_ids uuid[] default null)` untuk
--      menandai dibaca dengan verifikasi kepemilikan.
--   4. Mendaftarkan `seller_notifications` ke publikasi `supabase_realtime` secara idempoten.
--   5. Membuat trigger pada `orders` untuk menghasilkan notifikasi `order_new`,
--      `order_accepted`, dan `order_completed` tanpa notifikasi ganda.
--
-- Tabel Transisi Status Order -> Notifikasi:
--   +--------+------------------------+------------------------+-------------------------+---------------------------+
--   | Event  | payment_status         | fulfillment_status     | Kondisi                 | Notifikasi Dihasilkan     |
--   +--------+------------------------+------------------------+-------------------------+---------------------------+
--   | INSERT | apa saja               | apa saja               | seller_id IS NOT NULL   | order_new                 |
--   | UPDATE | Menunggu Bayar ->      | apa saja               | OLD NOT IN ('Lunas',    | order_accepted            |
--   |        | Lunas / Bayar di Tempat|                        |   'Bayar di Tempat')    |                           |
--   | UPDATE | Bayar di Tempat ->     | apa saja               | OLD IN ('Lunas',        | (TIDAK ada order_accepted)|
--   |        | Lunas                  |                        |   'Bayar di Tempat')    |                           |
--   | UPDATE | Lunas -> Lunas         | apa saja               | OLD IN ('Lunas', ...)   | (TIDAK ada order_accepted)|
--   | UPDATE | apa saja               | bukan Selesai ->       | OLD IS DISTINCT FROM    | order_completed           |
--   |        |                        | Selesai                |   'Selesai'             |                           |
--   | UPDATE | Bayar di Tempat ->     | Siap Kirim -> Selesai  | Gabungan baris 2 & 4    | HANYA order_completed     |
--   |        | Lunas (cash selesai)   |                        |                         | (bukan order_accepted)    |
--   +--------+------------------------+------------------------+-------------------------+---------------------------+
--   Catatan: `payment_mismatch` dibuat oleh trigger `_trg_hitl_verify_transfer` (migrasi 007).
--
-- Catatan Rollback:
--   - DROP TRIGGER IF EXISTS trg_orders_notifications ON public.orders;
--   - DROP FUNCTION IF EXISTS public._trg_orders_notifications();
--   - DROP FUNCTION IF EXISTS public.mark_notifications_read(UUID[]);
--   - ALTER PUBLICATION supabase_realtime DROP TABLE IF EXISTS public.seller_notifications; (opsional)
--   - DROP TABLE IF EXISTS public.seller_notifications;
-- ============================================================================

-- 1. Tabel seller_notifications (data JSONB tanpa nomor telepon pelanggan)
CREATE TABLE IF NOT EXISTS public.seller_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (
    type IN ('order_new', 'order_accepted', 'order_completed', 'payment_mismatch')
  ),
  order_id UUID NULL,
  data JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_seller_notifications_seller_created
  ON public.seller_notifications(seller_id, created_at DESC);

-- 2. RLS aktif: hanya SELECT milik sendiri, tanpa INSERT/UPDATE/DELETE langsung dari klien
ALTER TABLE public.seller_notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS seller_notifications_select_own ON public.seller_notifications;
CREATE POLICY seller_notifications_select_own
  ON public.seller_notifications
  FOR SELECT
  TO authenticated
  USING (seller_id = auth.uid());

-- 3. RPC menandai notifikasi telah dibaca
CREATE OR REPLACE FUNCTION public.mark_notifications_read(
  p_ids UUID[] DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  v_count INTEGER;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  IF p_ids IS NULL THEN
    UPDATE public.seller_notifications
       SET is_read = TRUE
     WHERE seller_id = v_uid
       AND is_read = FALSE;
  ELSE
    UPDATE public.seller_notifications
       SET is_read = TRUE
     WHERE seller_id = v_uid
       AND id = ANY(p_ids)
       AND is_read = FALSE;
  END IF;

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION public.mark_notifications_read(UUID[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_notifications_read(UUID[]) TO authenticated;

-- 4. Daftarkan ke publikasi supabase_realtime secara idempoten
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    IF NOT EXISTS (
      SELECT 1
        FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'seller_notifications'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.seller_notifications;
    END IF;
  END IF;
END
$$;

-- 5. Trigger notifikasi di tabel orders
CREATE OR REPLACE FUNCTION public._trg_orders_notifications()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_data JSONB;
  v_was_confirmed BOOLEAN;
  v_is_confirmed BOOLEAN;
BEGIN
  IF NEW.seller_id IS NULL THEN
    RETURN NEW;
  END IF;

  v_data := jsonb_build_object(
    'order_code', COALESCE(NEW.order_code, ''),
    'customer_name', COALESCE(NEW.customer_name, 'Pelanggan WA'),
    'total_amount', COALESCE(NEW.total_amount, 0),
    'payment_method', COALESCE(NEW.payment_method, 'transfer')
  );

  IF TG_OP = 'INSERT' THEN
    INSERT INTO public.seller_notifications (seller_id, type, order_id, data)
    VALUES (NEW.seller_id, 'order_new', NEW.id, v_data);
    RETURN NEW;
  END IF;

  -- TG_OP = 'UPDATE'
  v_was_confirmed := COALESCE(OLD.payment_status, '') IN ('Lunas', 'Bayar di Tempat');
  v_is_confirmed := COALESCE(NEW.payment_status, '') IN ('Lunas', 'Bayar di Tempat');

  -- Hanya emit order_accepted saat berpindah MASUK ke 'Lunas' atau 'Bayar di Tempat'
  -- Transisi 'Bayar di Tempat' -> 'Lunas' (saat cash selesai) tidak memicu order_accepted lagi.
  IF v_is_confirmed AND NOT v_was_confirmed THEN
    INSERT INTO public.seller_notifications (seller_id, type, order_id, data)
    VALUES (NEW.seller_id, 'order_accepted', NEW.id, v_data);
  END IF;

  IF NEW.fulfillment_status = 'Selesai'
     AND COALESCE(OLD.fulfillment_status, '') IS DISTINCT FROM 'Selesai' THEN
    INSERT INTO public.seller_notifications (seller_id, type, order_id, data)
    VALUES (NEW.seller_id, 'order_completed', NEW.id, v_data);
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public._trg_orders_notifications() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_orders_notifications ON public.orders;
CREATE TRIGGER trg_orders_notifications
  AFTER INSERT OR UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public._trg_orders_notifications();
