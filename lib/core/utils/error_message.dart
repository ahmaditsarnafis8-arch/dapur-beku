import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Ubah exception teknis menjadi pesan yang aman & mudah dipahami penjual.
String friendlyError(Object error) {
  if (error is AuthException) return _authMessage(error.message);
  if (error is PostgrestException) return error.message;
  if (error is SocketException || error is TimeoutException) {
    return 'Koneksi internet bermasalah. Coba lagi sebentar.';
  }
  if (error is RealtimeSubscribeException) {
    return 'Gagal tersambung ke data langsung. Coba muat ulang.';
  }
  return 'Terjadi kesalahan. Coba lagi.';
}

String _authMessage(String raw) {
  final msg = raw.toLowerCase();
  if (msg.contains('invalid login')) return 'Email atau kata sandi salah.';
  if (msg.contains('email not confirmed')) {
    return 'Email belum diverifikasi. Cek kotak masuk email kamu.';
  }
  if (msg.contains('already registered') || msg.contains('already exists')) {
    return 'Email sudah terdaftar. Silakan masuk.';
  }
  if (msg.contains('password')) return raw;
  return raw;
}
