/// Konstanta teks untuk informasi aplikasi ("Tentang Dapur Beku").
abstract final class AppInfo {
  static const appName = 'Dapur Beku';
  static const sheetTitle = 'Tentang Dapur Beku';
  static const semanticsLabel = 'Tentang Dapur Beku';

  static const description =
      'Aplikasi penjual Dapur Beku yang terhubung secara real-time ke bot '
      'WhatsApp AI untuk mengelola stok freezer, rekap order, dan jadwal pengiriman.';

  static const featuresTitle = 'Fitur Utama';
  static const features = <({String title, String subtitle})>[
    (
      title: 'Stok Freezer',
      subtitle: 'Pantau stok siap jual, stok dipesan, dan ubah jumlah stok cepat.',
    ),
    (
      title: 'Rekap Order',
      subtitle: 'Kelola pesanan masuk, konfirmasi bukti bayar, dan status kirim.',
    ),
    (
      title: 'Jadwal Kirim & Restock',
      subtitle: 'Atur pengiriman harian serta terapkan saran restock dari AI.',
    ),
    (
      title: 'Bot WA AI',
      subtitle: 'Tautkan nomor WhatsApp toko dan sesuaikan gaya bahasa bot.',
    ),
  ];

  static const developerSectionTitle = 'Pengembang & Kontak';

  // TODO(owner): Isi nama pengembang atau nama tim resmi sebelum rilis.
  static const developerName = 'TODO(owner): Nama Pengembang';

  // TODO(owner): Isi email atau kontak dukungan resmi sebelum rilis.
  static const supportContact = 'TODO(owner): kontak@contoh.id';

  // TODO(owner): Isi tahun rilis hak cipta sebelum rilis.
  static const copyrightYear = 'TODO(owner): Tahun Rilis';

  static const copyContactTooltip = 'Salin kontak';
  static const copyContactLabel = 'Salin';
  static const copyContactSuccess = 'Kontak disalin ke clipboard.';
  static const licenseButtonLabel = 'Lisensi open source';
  static const versionLoading = 'Memuat versi...';
  static const versionUnavailable = 'Versi aplikasi tidak tersedia';
}
