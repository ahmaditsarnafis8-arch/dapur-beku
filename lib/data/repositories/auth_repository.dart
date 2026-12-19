import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/content_filter.dart';
import '../models/seller_settings.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String storeName,
    required String email,
    required String password,
  }) async {
    final cleanStoreName = ContentFilter.sanitizeText(storeName);
    final nameErr = ContentFilter.validateCustomerFacingText(cleanStoreName);
    if (nameErr != null) {
      throw PostgrestException(message: nameErr);
    }

    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'store_name': cleanStoreName},
    );

    // Pastikan seller_settings milik toko ini sinkron dengan nama toko baru
    if (res.user != null && cleanStoreName.isNotEmpty) {
      await _client.from('seller_settings').upsert({
        'id': res.user!.id,
        'store_name': cleanStoreName,
        'payment_instruction': 'Silakan transfer lalu kirim foto bukti transfer ke chat ini ya Kak.',
      });
    }
    return res;
  }

  Future<void> resetPassword(String email) {
    return _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> updatePassword(String newPassword) {
    return _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<SellerProfile?> fetchProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final data = await _client
        .from('seller_profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) {
      return SellerProfile(
        id: user.id,
        storeName:
            (user.userMetadata?['store_name'] as String?) ?? 'Dapur Beku',
        email: user.email ?? '',
      );
    }
    return SellerProfile.fromMap(data);
  }

  Future<void> updateProfile({
    String? ownerName,
    String? storeName,
    String? storePhone,
  }) async {
    final user = currentUser;
    if (user == null) return;

    String? cleanStoreName;
    if (storeName != null) {
      cleanStoreName = ContentFilter.sanitizeText(storeName);
      final nameErr = ContentFilter.validateCustomerFacingText(cleanStoreName);
      if (nameErr != null) {
        throw PostgrestException(message: nameErr);
      }
    }

    await _client.from('seller_profiles').upsert({
      'id': user.id,
      'email': user.email ?? '',
      if (ownerName != null) 'owner_name': ownerName.trim(),
      if (cleanStoreName != null) 'store_name': cleanStoreName,
      if (storePhone != null) 'store_phone': storePhone.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    if (cleanStoreName != null) {
      await _client
          .from('seller_settings')
          .update({
            'store_name': cleanStoreName,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', user.id);
    }
  }
}
