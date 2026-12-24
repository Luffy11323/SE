// lib/utils/user_identity.dart
// Single source of truth for the authenticated Supabase user ID and JWT headers.
// Firebase has been completely removed. Never falls back to 'anonymous'.

import 'package:supabase_flutter/supabase_flutter.dart';

class AppIdentity {
  /// Current Supabase Auth user ID (UUID), or empty string if signed out.
  static String uid() {
    return Supabase.instance.client.auth.currentUser?.id ?? '';
  }

  /// Current Supabase access token (JWT), or empty string if signed out.
  static String accessToken() {
    return Supabase.instance.client.auth.currentSession?.accessToken ?? '';
  }

  /// Standard JSON + Authorization headers for backend API calls.
  static Map<String, String> authHeaders() {
    final token = accessToken();
    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static bool get isSignedIn => uid().isNotEmpty;
}
