-- ============================================================================
-- Dapur Beku — Migrasi 009: Edit Produk Atomik (Nama, Harga, Stok)
-- ============================================================================
-- Tujuan:
--   1. Menyediakan RPC `update_product` untuk memperbarui nama, harga, dan
--      stok tersedia secara atomik dengan row lock (`FOR UPDATE`).
--   2. Memverifikasi sesi login (`auth.uid()`) dan kepemilikan produk
--      (`seller_id = auth.uid()`).
--   3. Memvalidasi nama (tidak kosong, maks 80 karakter), harga (> 0), dan
--      stok tersedia (>= booked_stock, maks 999.999) dengan pesan Bahasa Indonesia.
--   4. Memperbarui snapshot `restock_alerts.product_name` pada alert aktif dan
--      menandai alert selesai bila stok siap jual > min_stock.
--   5. Membatasi hak eksekusi fungsi hanya untuk role `authenticated`.
--
-- Catatan Rollback:
--   - REVOKE ALL ON FUNCTION public.update_product(TEXT, TEXT, INTEGER, INTEGER)
--       FROM PUBLIC, anon, authenticated;
--   - DROP FUNCTION IF EXISTS public.update_product(TEXT, TEXT, INTEGER, INTEGER);
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_product(
  p_product_id TEXT,
  p_nama TEXT,
  p_harga INTEGER,
  p_available_stock INTEGER
)
RETURNS public.products
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID;
  v_nama TEXT;
  v_product public.products%ROWTYPE;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesi login tidak ditemukan';
  END IF;

  v_nama := TRIM(COALESCE(p_nama, ''));
  IF v_nama = '' THEN
    RAISE EXCEPTION 'Nama produk wajib diisi';
  END IF;
  IF char_length(v_nama) > 80 THEN
    RAISE EXCEPTION 'Nama produk maksimal 80 karakter';
  END IF;

  IF p_harga IS NULL OR p_harga <= 0 THEN
    RAISE EXCEPTION 'Harga produk harus lebih dari Rp 0';
  END IF;

  IF p_available_stock IS NULL OR p_available_stock < 0 THEN
    RAISE EXCEPTION 'Stok produk tidak valid';
  END IF;
  IF p_available_stock > 999999 THEN
    RAISE EXCEPTION 'Stok produk maksimal 999.999';
  END IF;

  SELECT * INTO v_product
    FROM public.products
   WHERE id = p_product_id
     AND seller_id = v_uid
   FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Produk tidak ditemukan';
  END IF;

  IF p_available_stock < v_product.booked_stock THEN
    RAISE EXCEPTION 'Stok tidak boleh kurang dari jumlah yang sedang dipesan pembeli (%)',
      v_product.booked_stock;
  END IF;

  UPDATE public.products
     SET nama = v_nama,
         harga = p_harga,
         available_stock = p_available_stock,
         updated_at = NOW()
   WHERE id = p_product_id
     AND seller_id = v_uid
  RETURNING * INTO v_product;

  UPDATE public.restock_alerts
     SET product_name = v_nama,
         is_resolved = CASE
           WHEN (v_product.available_stock - v_product.booked_stock) > v_product.min_stock
             THEN TRUE
           ELSE is_resolved
         END
   WHERE product_id = p_product_id
     AND (seller_id = v_uid OR seller_id IS NULL)
     AND is_resolved = FALSE;

  RETURN v_product;
END;
$$;

REVOKE ALL ON FUNCTION public.update_product(TEXT, TEXT, INTEGER, INTEGER)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_product(TEXT, TEXT, INTEGER, INTEGER)
  TO authenticated;
