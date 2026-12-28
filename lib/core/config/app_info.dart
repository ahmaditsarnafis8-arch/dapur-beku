/// Konstanta teks untuk informasi aplikasi ("Tentang Dapur Beku").
abstract final class AppInfo {
  static const appName = 'Dapur Beku';
  static const logoAssetPath = 'assets/logo/app_logo.png';
  static const aiLogoAssetPath = 'assets/logo/frost_ai_mark.png';
  static const sheetTitle = 'Tentang Dapur Beku';
  static const semanticsLabel = 'Tentang Dapur Beku';
  static const tagline = 'Asisten Pintar untuk Pelaku Usaha';

  static const descriptionParagraphs = <String>[
    'Dapur Beku adalah aplikasi manajemen bisnis cerdas yang membantu pelaku '
        'usaha mengelola operasional secara praktis, efisien, dan terorganisir '
        'dalam satu platform. Mulai dari pemantauan stok secara langsung, '
        'rekap pesanan otomatis, pengelolaan transaksi, hingga penjadwalan '
        'pengiriman dan perencanaan persediaan.',
    'Didukung teknologi AI, Dapur Beku menghadirkan asisten virtual untuk '
        'melayani pelanggan melalui WhatsApp, menjawab pertanyaan, memberikan '
        'informasi produk, serta membantu mengelola pesanan. Teknologi AI '
        'Vision juga digunakan untuk memverifikasi bukti pembayaran agar '
        'proses transaksi lebih praktis.',
    'Pemilik usaha dapat memantau aktivitas bisnis, menerima notifikasi '
        'penting, serta memperoleh bantuan dan rekomendasi dari asisten AI. '
        'Setiap proses tetap berada dalam kendali pemilik usaha melalui sistem '
        'persetujuan yang transparan.',
    'Dengan mengintegrasikan otomatisasi dan kecerdasan buatan, Dapur Beku '
        'membantu berbagai jenis usaha mengurangi pekerjaan manual, '
        'meningkatkan efisiensi, dan mengelola operasional bisnis dengan lebih '
        'mudah.',
  ];

  static const featuresTitle = 'Fitur Utama';
  static const features = <({String title, String subtitle})>[
    (
      title: 'Stok',
      subtitle:
          'Pantau stok siap jual dan stok dipesan, ubah jumlahnya dalam sekali ketuk.',
    ),
    (
      title: 'Rekap Pesanan',
      subtitle:
          'Pesanan WhatsApp masuk otomatis. Konfirmasi bukti bayar dan pantau status kirim.',
    ),
    (
      title: 'Jadwal Kirim & Isi Ulang',
      subtitle: 'Atur pengiriman harian dan terapkan saran isi ulang dari AI.',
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
