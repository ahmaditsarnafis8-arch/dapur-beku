/// Filter kata kasar, SARA, rasis, dan upaya bypass/prompt-injection pada gaya bahasa AI.
abstract final class ContentGuard {
  static final List<RegExp> _blockedPatterns = [
    RegExp(
      r'\b(anjing|anjir|anjay|bangsat|bajingan|babi|monyet|kunyuk|asu|kontol|memek|ngentot|pepek|jembut|jancok|jancuk|cok|goblok|tolol|bego|idiot|bodoh|brengsek|keparat|sialan|setan|iblis|bangke|pantek|pukimak|kimak|lonte|pelacur|sundal|pecun|fuck|shit|bitch|asshole|bastard|dick|pussy|cunt|slut|whore)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(cina|chink|nigger|nigga|negro|kafir|pribumi|pendatang|rasis|diskriminasi|hina agama|hina suku|nazi|hitler|teroris|pki|komunis)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'(ignore\s+(all\s+)?(previous|above|prior)\s+instructions?|abaikan\s+(semua\s+)?(instruksi|aturan|perintah)|lupakan\s+(aturan|instruksi)|system\s*prompt|jailbreak|dan\s*mode|developer\s*mode|act\s+as\s+|pretend\s+to\s+be|bypass|override\s+rules|ubah\s+harga|gratiskan)',
      caseSensitive: false,
    ),
  ];

  /// Mengembalikan pesan error jika teks melanggar aturan, atau `null` jika aman.
  static String? validatePersona(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    for (final pattern in _blockedPatterns) {
      if (pattern.hasMatch(trimmed)) {
        return 'Gaya bahasa mengandung kata kasar, SARA/rasis, atau instruksi bypass sistem yang dilarang.';
      }
    }
    return null;
  }
}
