import 'dart:convert';
import 'dart:io';
import 'dart:math';

class GopayOtpSession {
  const GopayOtpSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.merchantId,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresAt;
  final String merchantId;
}

/// Client ringan untuk login OTP GoPay Merchant langsung dari aplikasi penjual.
class GopayMerchantService {
  static const _gobizHost = 'https://api.gobiz.co.id';
  static const _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static String _formatPhone(String phone) {
    var clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.startsWith('0')) {
      clean = clean.substring(1);
    } else if (clean.startsWith('62')) {
      clean = clean.substring(2);
    }
    return clean;
  }

  static String _randomUuid() {
    final rng = Random.secure();
    String hex(int n) =>
        List.generate(n, (_) => rng.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
  }

  static void _applyHeaders(HttpHeaders headers, {String? bearerToken}) {
    headers.set('Accept', 'application/json, text/plain, */*');
    headers.set('Content-Type', 'application/json');
    headers.set('accept-language', 'id');
    headers.set('authentication-type', 'go-id');
    headers.set('gojek-country-code', 'ID');
    headers.set('gojek-timezone', 'Asia/Jakarta');
    headers.set('origin', 'https://portal.gofoodmerchant.co.id');
    headers.set('referer', 'https://portal.gofoodmerchant.co.id/');
    headers.set('user-agent', _ua);
    headers.set('x-appid', 'go-biz-web-dashboard');
    headers.set('x-appversion', 'platform-v3.131.0-93e290ae');
    headers.set('x-deviceos', 'Web');
    headers.set('x-phonemake', 'Windows 10 64-bit');
    headers.set('x-phonemodel', 'Chrome on Windows');
    headers.set('x-platform', 'Web');
    headers.set('x-uniqueid', _randomUuid());
    headers.set('x-user-locale', 'id-ID');
    headers.set('x-user-type', 'merchant');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      headers.set('Authorization', 'Bearer $bearerToken');
    }
  }

  static Future<Map<String, dynamic>> _requestJson(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
    String? bearerToken,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.openUrl(method, uri);
      _applyHeaders(req.headers, bearerToken: bearerToken);
      if (body != null) {
        req.write(jsonEncode(body));
      }
      final resp = await req.close().timeout(const Duration(seconds: 15));
      final raw = await utf8.decoder.bind(resp).join();
      final decoded = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw);
      final map = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'data': decoded};

      if (resp.statusCode >= 400) {
        final errors = map['errors'];
        final msg = (errors is List && errors.isNotEmpty && errors.first is Map)
            ? (errors.first['message']?.toString() ?? 'Permintaan ditolak')
            : (map['message']?.toString() ?? 'HTTP ${resp.statusCode}');
        throw HttpException(msg);
      }
      return map;
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> requestOtp(String phoneNumber) async {
    final cleanPhone = _formatPhone(phoneNumber);
    if (cleanPhone.length < 9) {
      throw const FormatException('Nomor HP GoPay Merchant tidak valid.');
    }
    final res = await _requestJson(
      'POST',
      Uri.parse('$_gobizHost/goid/login/request'),
      body: {
        'client_id': 'go-biz-web-new',
        'phone_number': cleanPhone,
        'country_code': '62',
      },
    );
    final data = (res['data'] is Map<String, dynamic>)
        ? res['data'] as Map<String, dynamic>
        : res;
    final token = data['otp_token']?.toString() ?? '';
    if (token.isEmpty) {
      throw const HttpException('Token OTP tidak diterima dari GoBiz.');
    }
    return token;
  }

  static Future<GopayOtpSession> verifyOtp({
    required String otp,
    required String otpToken,
  }) async {
    final res = await _requestJson(
      'POST',
      Uri.parse('$_gobizHost/goid/token'),
      body: {
        'client_id': 'go-biz-web-new',
        'grant_type': 'otp',
        'data': {'otp': otp.trim(), 'otp_token': otpToken.trim()},
      },
    );
    final data = (res['data'] is Map<String, dynamic>)
        ? res['data'] as Map<String, dynamic>
        : res;
    final accessToken = data['access_token']?.toString() ?? '';
    final refreshToken = data['refresh_token']?.toString() ?? '';
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    if (accessToken.isEmpty) {
      throw const HttpException('Verifikasi OTP gagal, access token kosong.');
    }

    var merchantId = '';
    try {
      final outletsRes = await _requestJson(
        'GET',
        Uri.parse('$_gobizHost/v1/merchants/search?page=1&page_size=20'),
        bearerToken: accessToken,
      );
      final merchants =
          outletsRes['merchants'] ??
          (outletsRes['data'] is Map ? outletsRes['data']['merchants'] : null);
      if (merchants is List && merchants.isNotEmpty && merchants.first is Map) {
        merchantId = merchants.first['id']?.toString() ?? '';
      }
    } catch (_) {
      // Merchant ID opsional jika akun single-outlet
    }

    return GopayOtpSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: DateTime.now().millisecondsSinceEpoch + expiresIn * 1000,
      merchantId: merchantId,
    );
  }
}
