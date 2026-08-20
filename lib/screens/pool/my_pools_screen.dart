// lib/screens/pool/my_pools_screen.dart
// Engine 3 — My Pools list.
// Reads pools from Firestore, shows response count, threshold unlock state,
// and share + view submission actions. Premium UI matching Engine 1 & 2.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';

class MyPoolsScreen extends StatelessWidget {
  const MyPoolsScreen({super.key});

  String _userId() {
    final supaUser = Supabase.instance.client.auth.currentUser;
    final fireUser = FirebaseAuth.instance.currentUser;
    return supaUser?.id ?? fireUser?.uid ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final userId = _userId();

    if (userId.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Center(
          child: Text('Please log in to view your pools.',
              style: TextStyle(color: AppColors.textLight)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top bar ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textLight, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Muhasabah Pools',
                            style: TextStyle(
                                color: AppColors.textLight,
                                fontSize: 20,
                                fontWeight: FontWeight.w700)),
                        Text('Your active feedback pools',
                            style: TextStyle(
                                color: AppColors.textLight,
                                fontSize: 12,
                                fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                  // New pool button
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.createPool),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF38D9C0).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color:
                                const Color(0xFF38D9C0).withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded,
                              color: Color(0xFF38D9C0), size: 18),
                          SizedBox(width: 4),
                          Text('New Pool',
                              style: TextStyle(
                                  color: Color(0xFF38D9C0),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Pool list ────────────────────────────────────────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('feedbackPools')
                    .where('ownerUserId', isEqualTo: userId)
                    .orderBy('creationTimestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.accentGreen));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState(context);
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    physics: const BouncingScrollPhysics(),
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      final doc = snapshot.data!.docs[index];
                      return _PoolCard(poolDoc: doc);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF38D9C0).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group_outlined,
                  color: Color(0xFF38D9C0), size: 40),
            ),
            const SizedBox(height: 24),
            const Text(
              'No pools yet',
              style: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              'Create your first Muhasabah Pool to start collecting anonymous peer reflection.',
              style: TextStyle(
                  color: AppColors.textLight.withValues(alpha: 0.6),
                  fontSize: 14,
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.createPool),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38D9C0),
                foregroundColor: AppColors.primaryDark,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Pool',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Individual pool card ──────────────────────────────────────────────────────
class _PoolCard extends StatelessWidget {
  final QueryDocumentSnapshot poolDoc;

  const _PoolCard({required this.poolDoc});

  @override
  Widget build(BuildContext context) {
    final data = poolDoc.data() as Map<String, dynamic>;
    final category = data['category'] as String? ?? 'General';
    final token = data['shareLinkToken'] as String? ?? '';
    final minThreshold = (data['minThreshold'] as int?) ?? 5;
    final createdAt = (data['creationTimestamp'] as Timestamp?)?.toDate();
    final shareLink = 'https://self-evaluator.app/feedback/$token';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('feedbackPools/${poolDoc.id}/submissions')
          .snapshots(),
      builder: (context, subSnap) {
        final responseCount = subSnap.data?.docs.length ?? 0;
        final isUnlocked = responseCount >= minThreshold;
        final progress = (responseCount / minThreshold).clamp(0.0, 1.0);
        final accent = isUnlocked
            ? AppColors.accentGreen
            : const Color(0xFF38D9C0);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accent.withValues(alpha: isUnlocked ? 0.4 : 0.2),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isUnlocked
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                          color: accent,
                          size: 13,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isUnlocked ? 'Unlocked' : 'Collecting',
                          style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (createdAt != null)
                    Text(
                      '${createdAt.day}/${createdAt.month}/${createdAt.year}',
                      style: TextStyle(
                          color: AppColors.textLight.withValues(alpha: 0.4),
                          fontSize: 11),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              Text(
                category,
                style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w700),
              ),

              const SizedBox(height: 14),

              // ── Progress bar ─────────────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$responseCount / $minThreshold responses',
                        style: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      Text(
                        isUnlocked
                            ? '✓ Results ready'
                            : '${minThreshold - responseCount} more to unlock',
                        style: TextStyle(
                            color:
                                AppColors.textLight.withValues(alpha: 0.5),
                            fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor:
                          AppColors.primaryDark.withValues(alpha: 0.5),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Actions ──────────────────────────────────────────────────
              Row(
                children: [
                  // Share
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Haptic.selection();
                        await SharePlus.instance.share(
                          ShareParams(
                            text:
                                'Give me anonymous feedback on my $category! $shareLink',
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textLight,
                        side: BorderSide(
                            color: AppColors.textLight.withValues(alpha: 0.25)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share',
                          style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // View results
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isUnlocked
                          ? () => _showResults(context, poolDoc.id, category)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        disabledBackgroundColor:
                            AppColors.cardBackground.withValues(alpha: 0.3),
                        foregroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      icon: Icon(
                          isUnlocked
                              ? Icons.bar_chart_rounded
                              : Icons.lock_rounded,
                          size: 16),
                      label: Text(isUnlocked ? 'Results' : 'Locked',
                          style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showResults(BuildContext context, String poolId, String category) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ResultsSheet(poolId: poolId, category: category),
    );
  }
}

// ─── Results bottom sheet ──────────────────────────────────────────────────────
class _ResultsSheet extends StatelessWidget {
  final String poolId;
  final String category;

  const _ResultsSheet({required this.poolId, required this.category});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(
              color: AppColors.accentGreen.withValues(alpha: 0.2), width: 1),
        ),
        child: Column(
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textLight.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Row(
                children: [
                  Icon(Icons.bar_chart_rounded,
                      color: AppColors.accentGreen, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    '$category Results',
                    style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 18,
                        fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('feedbackPools/$poolId/submissions')
                    .snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return const Center(
                        child: Text('No submissions yet.',
                            style: TextStyle(color: AppColors.textLight)));
                  }

                  // Aggregate scores per question
                  final Map<String, List<int>> scores = {};
                  for (final doc in snap.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final answers =
                        data['answers'] as Map<String, dynamic>? ?? {};
                    answers.forEach((qId, score) {
                      scores.putIfAbsent(qId, () => []);
                      if (score is int) scores[qId]!.add(score);
                    });
                  }

                  return ListView(
                    controller: controller,
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Summary banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.accentGreen.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.accentGreen
                                  .withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${snap.data!.docs.length} anonymous responses',
                              style: TextStyle(
                                  color: AppColors.accentGreen,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Results shown as aggregated patterns only — no individual responses are visible.',
                              style: TextStyle(
                                  color: AppColors.textLight
                                      .withValues(alpha: 0.6),
                                  fontSize: 12,
                                  height: 1.4),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Per-question avg bars
                      ...scores.entries.map((e) {
                        final avg =
                            e.value.reduce((a, b) => a + b) / e.value.length;
                        final pct = avg / 5;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(e.key,
                                      style: TextStyle(
                                          color: AppColors.textLight
                                              .withValues(alpha: 0.7),
                                          fontSize: 12)),
                                  Text('${avg.toStringAsFixed(1)} / 5',
                                      style: TextStyle(
                                          color: AppColors.accentGreen,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 8,
                                  backgroundColor: AppColors.primaryDark
                                      .withValues(alpha: 0.5),
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(
                                    pct > 0.7
                                        ? AppColors.accentGreen
                                        : pct > 0.4
                                            ? Colors.amber
                                            : Colors.redAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
