/// Konstanta teks untuk informasi aplikasi ("Tentang Dapur Beku").
abstract final class AppInfo {
  static const appName = 'Dapur Beku';
  static const logoAssetPath = 'assets/logo/app_logo.png';
  static const sheetTitle = 'Tentang Dapur Beku';
  static const semanticsLabel = 'Tentang Dapur Beku';
  static const tagline = 'Asisten pintar penjual frozen food';

  static const descriptionParagraphs = <String>[
    'Dapur Beku membantu penjual frozen food mengelola usaha dari satu '
        'aplikasi: stok freezer terpantau real-time, pesanan WhatsApp direkap '
        'otomatis, dan jadwal kirim serta restock tersusun rapi.',
    'Bot WhatsApp AI melayani pembeli dengan gaya bahasamu, memeriksa bukti '
        'transfer dengan AI Vision, lalu meminta persetujuanmu sebelum stok '
        'dipotong. Kamu tetap pegang kendali.',
  ];

  static const featuresTitle = 'Fitur Utama';
  static const features = <({String title, String subtitle})>[
    (
      title: 'Stok Freezer',
      subtitle:
          'Pantau stok siap jual dan stok dipesan, ubah jumlahnya dalam sekali ketuk.',
    ),
    (
      title: 'Rekap Order',
      subtitle:
          'Pesanan WhatsApp masuk otomatis. Konfirmasi bukti bayar dan pantau status kirim.',
    ),
    (
      title: 'Jadwal Kirim & Restock',
      subtitle: 'Atur pengiriman harian dan terapkan saran restock dari AI.',
    ),
    (
      title: 'Bot WA AI',
      subtitle:
          'Tautkan nomor WhatsApp toko, lalu atur gaya bahasa dan mode respon bot.',
    ),
  ];

  static const versionLoading = 'Memuat versi...';
  static const versionUnavailable = 'Versi aplikasi tidak tersedia';
}
