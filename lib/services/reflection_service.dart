// lib/services/reflection_service.dart
// Supabase-only ReflectionService (strict RLS: user_id = auth.uid()).

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReflectionService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final String _table = 'reflections';

  Future<String?> saveReflection({
    required String category,
    required DateTime startedAt,
    required Map<String, int> answers,
    required Map<String, dynamic> summary,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final res = await _supabase
          .from(_table)
          .insert({
            'user_id': user.id,
            'category': category,
            'started_at': startedAt.toUtc().toIso8601String(),
            'completed_at': DateTime.now().toUtc().toIso8601String(),
            'answers': answers,
            'summary': summary,
          })
          .select('id')
          .single();

      await _supabase.from('profiles').upsert({
        'id': user.id,
        'last_reflection_date': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      return res['id']?.toString();
    } catch (e) {
      if (kDebugMode) print('Error saving reflection: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getUserReflections() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final rows = await _supabase
          .from(_table)
          .select()
          .eq('user_id', user.id)
          .order('completed_at', ascending: false);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      if (kDebugMode) print('Error loading reflections: $e');
      return [];
    }
  }

  Future<bool> deleteReflection(String reflectionId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return false;

    try {
      await _supabase
          .from(_table)
          .delete()
          .eq('id', reflectionId)
          .eq('user_id', user.id);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting reflection: $e');
      return false;
    }
  }
}
