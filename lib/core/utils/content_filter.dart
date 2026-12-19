import 'blocked_terms.dart';

/// Filter teks murni untuk input yang ikut ditampilkan ke pembeli
/// (`ai_persona`, `payment_instruction`, dan `store_name`).
///
/// Jangan diterapkan ke nama produk karena istilah bahan makanan tertentu
/// (misalnya "babi") dapat sah digunakan di toko makanan.
///
/// CATATAN KEAMANAN: Blocklist ini hanya filter kesopanan dasar dan BUKAN
/// pengaman terhadap prompt injection ke LLM.
abstract final class ContentFilter {
  static const int maxPersonaLength = 300;

  static const String blockedErrorMessage =
      'Teks mengandung kata yang tidak diperbolehkan. Mohon ubah.';

  static const String personaTooLongMessage =
      'Gaya bahasa maksimal $maxPersonaLength karakter.';

  static final RegExp _zeroWidthChars = RegExp(
    r'[\u200B-\u200F\u202A-\u202E\uFEFF]',
  );

  static final RegExp _singleLineControlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _multiLineControlChars = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]',
  );

  static final RegExp _combiningMarks = RegExp(r'[\u0300-\u036F]');
  static final RegExp _inWordSeparators = RegExp(
    r'(?<=[a-z0-9@$])[._\-*~`^|]+(?=[a-z0-9@$])',
  );
  static final RegExp _nonTokenChars = RegExp(r'[^a-z0-9@$]+');
  static final RegExp _hasLetterOrSymbol = RegExp(r'[a-z@$]');
  static final RegExp _tripleRepeat = RegExp(r'(.)\1{2,}');
  static final RegExp _anyRepeat = RegExp(r'(.)\1+');

  static const Map<String, String> _diacritics = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'ā': 'a',
    'ă': 'a',
    'ą': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'ē': 'e',
    'ĕ': 'e',
    'ė': 'e',
    'ę': 'e',
    'ě': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ĩ': 'i',
    'ī': 'i',
    'ĭ': 'i',
    'į': 'i',
    'ı': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ø': 'o',
    'ō': 'o',
    'ŏ': 'o',
    'ő': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ũ': 'u',
    'ū': 'u',
    'ŭ': 'u',
    'ů': 'u',
    'ű': 'u',
    'ų': 'u',
    'ñ': 'n',
    'ń': 'n',
    'ņ': 'n',
    'ň': 'n',
    'ç': 'c',
    'ć': 'c',
    'ĉ': 'c',
    'ċ': 'c',
    'č': 'c',
    'ý': 'y',
    'ÿ': 'y',
    'ŷ': 'y',
    'ś': 's',
    'ŝ': 's',
    'ş': 's',
    'š': 's',
    'ź': 'z',
    'ż': 'z',
    'ž': 'z',
  };

  /// Buang karakter kontrol & karakter tak terlihat, lalu rapikan spasi tepi.
  static String sanitizeText(String input, {bool allowNewlines = false}) {
    var out = input.replaceAll(_zeroWidthChars, '');
    if (allowNewlines) {
      out = out
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n')
          .replaceAll(_multiLineControlChars, '');
    } else {
      out = out
          .replaceAll(_singleLineControlChars, ' ')
          .replaceAll(RegExp(r' {2,}'), ' ');
    }
    return out.trim();
  }

  /// Validasi khusus input Gaya Bahasa Bot (`ai_persona`).
  /// Mengembalikan null jika valid, atau pesan error generik jika tidak valid.
  static String? validateAiPersona(String input) {
    final cleaned = sanitizeText(input);
    if (cleaned.length > maxPersonaLength) {
      return personaTooLongMessage;
    }
    if (containsBlockedContent(cleaned)) {
      return blockedErrorMessage;
    }
    return null;
  }

  /// Validasi teks umum yang dilihat pembeli (mis. `payment_instruction`, nama toko).
  static String? validateCustomerFacingText(String input) {
    final cleaned = sanitizeText(input, allowNewlines: true);
    if (containsBlockedContent(cleaned)) {
      return blockedErrorMessage;
    }
    return null;
  }

  /// Mengembalikan true jika teks mengandung kata/frasa terlarang setelah normalisasi.
  static bool containsBlockedContent(String input) {
    if (input.trim().isEmpty) return false;

    final base = _stripDiacritics(
      input.replaceAll(_zeroWidthChars, '').toLowerCase(),
    );

    // Jalur 1: pisah semua pemisah non-alfanumerik (tangkap "anjing.banget", "a.n.j.i.n.g").
    final splitTokens = _tokenize(base);
    if (_matchesStream(splitTokens)) return true;

    // Jalur 2: hapus pemisah di dalam kata (tangkap "an.jing", "ko-ntol", "b_a_b_i").
    var collapsed = base;
    for (var i = 0; i < 4; i++) {
      final next = collapsed.replaceAll(_inWordSeparators, '');
      if (next == collapsed) break;
      collapsed = next;
    }
    final joinedTokens = _tokenize(collapsed);
    if (_matchesStream(joinedTokens)) return true;

    return false;
  }

  static List<String> _tokenize(String normalized) {
    return normalized
        .split(_nonTokenChars)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
  }

  static bool _matchesStream(List<String> rawTokens) {
    if (rawTokens.isEmpty) return false;

    // Gabungkan deretan token 1-karakter (>= 3 token berturut-turut),
    // misalnya "a n j i n g" atau "4 n j 1 n g".
    final mergedTokens = <String>[];
    var i = 0;
    while (i < rawTokens.length) {
      if (rawTokens[i].length == 1) {
        var j = i;
        final buf = StringBuffer();
        while (j < rawTokens.length && rawTokens[j].length == 1) {
          buf.write(rawTokens[j]);
          j++;
        }
        if (j - i >= 3) {
          mergedTokens.add(buf.toString());
        } else {
          for (var k = i; k < j; k++) {
            mergedTokens.add(rawTokens[k]);
          }
        }
        i = j;
      } else {
        mergedTokens.add(rawTokens[i]);
        i++;
      }
    }

    final normalizedTokens = mergedTokens
        .map(_applyLeetspeakIfText)
        .toList(growable: false);

    // 1. Pencocokan kata utuh/token (termasuk peringkasan huruf berulang).
    for (final token in normalizedTokens) {
      if (_matchesBlockedWord(token)) return true;
    }

    // 2. Tangkap pemecahan 2 fragmen pendek seperti "an jing" atau "ko ntol".
    for (var idx = 0; idx < normalizedTokens.length - 1; idx++) {
      final a = normalizedTokens[idx];
      final b = normalizedTokens[idx + 1];
      if (a.length <= 2 || b.length <= 2) {
        final combined = _applyLeetspeakIfText('$a$b');
        if (combined.length >= 3 && _matchesBlockedWord(combined)) {
          return true;
        }
      }
    }

    // 3. Pencocokan frasa multi-kata (2-3 token berurutan).
    for (var idx = 0; idx < normalizedTokens.length; idx++) {
      if (idx + 1 < normalizedTokens.length) {
        final two = '${normalizedTokens[idx]} ${normalizedTokens[idx + 1]}';
        if (BlockedTerms.phrases.contains(two)) return true;
      }
      if (idx + 2 < normalizedTokens.length) {
        final three =
            '${normalizedTokens[idx]} ${normalizedTokens[idx + 1]} ${normalizedTokens[idx + 2]}';
        if (BlockedTerms.phrases.contains(three)) return true;
      }
    }

    return false;
  }

  static final Set<String> _deduplicatedLongWords = BlockedTerms.allWords
      .map((w) => w.replaceAllMapped(_anyRepeat, (m) => m[1]!))
      .where((w) => w.length >= 4)
      .toSet();

  static bool _matchesBlockedWord(String token) {
    if (token.isEmpty) return false;
    if (BlockedTerms.allWords.contains(token)) return true;

    final collapsedTripleToOne = token.replaceAllMapped(
      _tripleRepeat,
      (m) => m[1]!,
    );
    if (BlockedTerms.allWords.contains(collapsedTripleToOne)) return true;

    final collapsedAllToOne = token.replaceAllMapped(
      _anyRepeat,
      (m) => m[1]!,
    );
    if (BlockedTerms.allWords.contains(collapsedAllToOne) ||
        _deduplicatedLongWords.contains(collapsedAllToOne)) {
      return true;
    }

    return false;
  }

  static String _applyLeetspeakIfText(String token) {
    // Hindari mengubah token angka murni (mis. "455", "10000") menjadi huruf.
    if (!_hasLetterOrSymbol.hasMatch(token)) return token;
    final buf = StringBuffer();
    for (var i = 0; i < token.length; i++) {
      final ch = token[i];
      buf.write(switch (ch) {
        '4' || '@' => 'a',
        '3' => 'e',
        '1' => 'i',
        '0' => 'o',
        '5' || r'$' => 's',
        _ => ch,
      });
    }
    return buf.toString();
  }

  static String _stripDiacritics(String input) {
    final cleaned = input.replaceAll(_combiningMarks, '');
    final buf = StringBuffer();
    for (var i = 0; i < cleaned.length; i++) {
      final ch = cleaned[i];
      buf.write(_diacritics[ch] ?? ch);
    }
    return buf.toString();
  }
}
