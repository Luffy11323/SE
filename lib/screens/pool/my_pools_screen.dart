// lib/screens/pool/my_pools_screen.dart
// Supabase-only Feedback Pool screen.
// - Reads owner's pools from Supabase `pools` table (strict RLS: owner_id = auth.uid())
// - Fetches aggregates ONLY via `get_pool_aggregates` RPC (never raw submissions!)
// - Share links point to AppConfig.feedbackWebUrl (free static host)

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:self_evaluator/config/app_config.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:self_evaluator/utils/user_identity.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';

class MyPoolsScreen extends StatefulWidget {
  const MyPoolsScreen({super.key});

  @override
  State<MyPoolsScreen> createState() => _MyPoolsScreenState();
}

class _MyPoolsScreenState extends State<MyPoolsScreen> {
  final _supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _poolsFuture;

  @override
  void initState() {
    super.initState();
    _poolsFuture = _loadPools();
  }

  Future<List<Map<String, dynamic>>> _loadPools() async {
    final userId = AppIdentity.uid();
    if (userId.isEmpty) return [];

    try {
      final rows = await _supabase
          .from('pools')
          .select('id, category, share_token, min_threshold, response_count, created_at')
          .eq('owner_id', userId)
          .order('created_at', ascending: false);

      final pools = List<Map<String, dynamic>>.from(rows);
      for (final pool in pools) {
        try {
          final agg = await _supabase.rpc(
            'get_pool_aggregates',
            params: {'p_pool_id': pool['id']},
          );
          pool['aggregates'] = agg;
        } catch (_) {
          pool['aggregates'] = null;
        }
      }
      return pools;
    } catch (e) {
      debugPrint('Load pools error: $e');
      return [];
    }
  }

  void _refresh() {
    setState(() {
      _poolsFuture = _loadPools();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = AppIdentity.uid();

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: IslamicPatternBackground(
        topHeight: 150,
        bottomHeight: 150,
        opacity: 0.075,
        child: SafeArea(
          child: Column(
            children: [
              // ── Top bar ─────────────────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.navBackground.withValues(alpha: 0.88),
                  border: Border(
                    bottom: BorderSide(color: AppColors.faintBorder),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.textLight,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Feedback Pool',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Anonymous insights from trusted friends',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.add_rounded,
                        color: AppColors.textLight,
                        size: 24,
                      ),
                      tooltip: 'Create new pool',
                      onPressed: () async {
                        await Navigator.pushNamed(context, AppRoutes.createPool);
                        _refresh();
                      },
                    ),
                  ],
                ),
              ),

              Expanded(
                child: userId.isEmpty
                    ? _buildSignedOutState(context)
                    : RefreshIndicator(
                        color: AppColors.accentTeal,
                        onRefresh: () async => _refresh(),
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: _poolsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.accentTeal,
                                ),
                              );
                            }

                            final pools = snapshot.data ?? [];
                            final latestToken = pools.isNotEmpty
                                ? (pools.first['share_token'] as String? ?? 'new')
                                : 'new';

                            return ListView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                              children: [
                                _buildCreateCard(latestToken),
                                const SizedBox(height: 18),
                                if (pools.isEmpty) ...[
                                  _buildStatusCard(
                                    title: 'Patience & Humility Pool',
                                    received: 0,
                                    threshold: 5,
                                  ),
                                  const SizedBox(height: 18),
                                  _buildSummaryCard(const [
                                    ('Gentle speech in difficult moments', 0.0),
                                    ('Listening before responding', 0.0),
                                  ]),
                                ] else
                                  ...pools.map(_buildPoolSection),
                              ],
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignedOutState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.accentTeal,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'Please sign in to manage your Feedback Pools.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textLight, fontSize: 15.5),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, AppRoutes.login),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentTeal,
                foregroundColor: AppColors.textDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateCard(String token) {
    final shareUrl = '${AppConfig.feedbackWebUrl}?pool=$token';
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Create a Feedback Pool',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ask trusted friends for honest, anonymous insights.',
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF10141C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Text(
              shareUrl.replaceFirst('https://', ''),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFFB8C0CC),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Haptic.selection();
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Would you share brief, anonymous feedback to help me grow? $shareUrl',
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentTeal,
                foregroundColor: AppColors.textDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: const Text(
                'Share link with friends',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPoolSection(Map<String, dynamic> pool) {
    final category = pool['category'] as String? ?? 'Patience & Humility';
    final threshold = (pool['min_threshold'] as int?) ?? 5;
    final agg = pool['aggregates'] as Map<String, dynamic>?;
    final count = (agg?['response_count'] as int?) ??
        (pool['response_count'] as int?) ??
        0;
    final unlocked = (agg?['is_unlocked'] as bool?) ?? (count >= threshold);
    final rawAverages = (agg?['averages'] as Map?) ?? {};

    final metrics = (!unlocked || rawAverages.isEmpty)
        ? const [
            ('Gentle speech in difficult moments', 0.0),
            ('Listening before responding', 0.0),
          ]
        : rawAverages.entries
            .take(5)
            .map((e) => (
                  e.key.toString(),
                  (e.value as num).toDouble(),
                ))
            .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          _buildStatusCard(
            title: '$category Pool',
            received: count,
            threshold: threshold,
          ),
          const SizedBox(height: 14),
          _buildSummaryCard(metrics),
        ],
      ),
    );
  }

  static Widget _buildStatusCard({
    required String title,
    required int received,
    required int threshold,
  }) {
    final unlocked = received >= threshold;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unlocked
              ? AppColors.accentTeal.withValues(alpha: 0.45)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  unlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                  size: 14,
                  color: AppColors.textLight,
                ),
                const SizedBox(width: 6),
                Text(
                  '$received of $threshold responses received',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Averages unlock at $threshold responses to protect anonymity. Individual answers are never shown.',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildSummaryCard(List<(String, double)> metrics) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Current Summary (Averages Only)',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'No individual answers are ever revealed',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          ...metrics.map((m) {
            final label = m.$1;
            final avg = m.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textLight,
                          ),
                        ),
                      ),
                      Text(
                        avg > 0 ? '${avg.toStringAsFixed(1)} / 5' : 'Locked',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentTeal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (avg / 5.0).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accentTeal,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
