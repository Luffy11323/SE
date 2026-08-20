// lib/screens/pool/create_pool_screen.dart
// Engine 3 — Muhasabah Pool creation.
// Creates a pool in Firestore (primary) + Supabase pools table (secondary).
// Generates a shareable token. Category uses the same taxonomy as Engines 1 & 2.

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/models/feedback_question_model.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';

class CreatePoolScreen extends StatefulWidget {
  const CreatePoolScreen({super.key});

  @override
  State<CreatePoolScreen> createState() => _CreatePoolScreenState();
}

class _CreatePoolScreenState extends State<CreatePoolScreen>
    with SingleTickerProviderStateMixin {
  // Shared category taxonomy (matches Engine 1 & 2)
  static const _categories = [
    {'name': 'Professional Life',   'icon': Icons.work_outline_rounded,        'color': Color(0xFF2196F3)},
    {'name': 'Relationships',       'icon': Icons.favorite_border_rounded,     'color': Color(0xFFE91E63)},
    {'name': 'Personal Growth',     'icon': Icons.auto_graph_rounded,          'color': Color(0xFF9C27B0)},
    {'name': 'Health & Wellness',   'icon': Icons.self_improvement_rounded,    'color': Color(0xFF4CAF50)},
    {'name': 'Spiritual Practice',  'icon': Icons.mosque_rounded,              'color': Color(0xFF00BCD4)},
    {'name': 'Family Life',         'icon': Icons.home_rounded,                'color': Color(0xFFFF9800)},
    {'name': 'Financial Wellbeing', 'icon': Icons.account_balance_rounded,     'color': Color(0xFF8BC34A)},
    {'name': 'Community Service',   'icon': Icons.volunteer_activism_rounded,  'color': Color(0xFFFFB347)},
    {'name': 'Self-Improvement',    'icon': Icons.psychology_rounded,          'color': Color(0xFF7C6DFA)},
  ];

  String? _selectedCategory;
  List<FeedbackQuestion> _allQuestions = [];
  bool _isLoadingQuestions = true;
  bool _isCreating = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _animCtrl.forward();
    _loadQuestions();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      final json =
          await rootBundle.loadString('assets/data/feedback_questions.json');
      final list = jsonDecode(json) as List;
      setState(() {
        _allQuestions =
            list.map((j) => FeedbackQuestion.fromJson(j as Map<String, dynamic>)).toList();
        _isLoadingQuestions = false;
      });
    } catch (_) {
      setState(() => _isLoadingQuestions = false);
    }
  }

  String _generateToken(int length) {
    final r = Random.secure();
    final bytes = List<int>.generate(length, (_) => r.nextInt(256));
    return base64Url.encode(bytes).substring(0, length);
  }

  List<String> _questionsForCategory(String category) =>
      _allQuestions
          .where((q) => q.category == category)
          .map((q) => q.id)
          .toList();

  Future<void> _createPool() async {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a category first.')));
      return;
    }

    final questionIds = _questionsForCategory(_selectedCategory!);
    // Fallback: use all questions if none match (data may use different category names)
    final ids = questionIds.isNotEmpty
        ? questionIds
        : _allQuestions.take(5).map((q) => q.id).toList();

    final fireUser = FirebaseAuth.instance.currentUser;
    final supaUser = Supabase.instance.client.auth.currentUser;
    final userId = supaUser?.id ?? fireUser?.uid ?? 'anonymous';

    if (userId == 'anonymous') {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in.')));
      return;
    }

    setState(() => _isCreating = true);
    Haptic.selection();

    try {
      final token = _generateToken(10);

      // ── Primary write: Firestore (existing schema) ─────────────────────────
      await FirebaseFirestore.instance.collection('feedbackPools').add({
        'ownerUserId': userId,
        'category': _selectedCategory,
        'creationTimestamp': FieldValue.serverTimestamp(),
        'shareLinkToken': token,
        'selectedQuestionIds': ids,
        'responseCount': 0,
        'minThreshold': 5, // must reach 5 responses before results unlock
      });

      // ── Secondary write: Supabase (future backend alignment) ───────────────
      try {
        await Supabase.instance.client.from('pools').upsert({
          'owner_id': userId,
          'category': _selectedCategory,
          'share_token': token,
          'question_ids': ids,
          'min_threshold': 5,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (_) {
        // Supabase pools table may not exist yet — non-fatal
      }

      Haptic.success();

      if (mounted) {
        _showSuccessSheet(token);
      }
    } catch (e) {
      Haptic.error();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to create pool: $e')));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  void _showSuccessSheet(String token) {
    final link = 'https://self-evaluator.app/feedback/$token';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SuccessSheet(
        category: _selectedCategory!,
        shareLink: link,
        token: token,
        onDone: () {
          Navigator.pop(context); // close sheet
          Navigator.pop(context); // return to pools list
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Top bar ───────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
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
                          Text(
                            'New Muhasabah Pool',
                            style: TextStyle(
                              color: AppColors.textLight,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Collect anonymous peer reflection',
                            style: TextStyle(
                              color: AppColors.textLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Info banner ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38D9C0).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xFF38D9C0).withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined,
                          color: Color(0xFF38D9C0), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Results only unlock after 5 anonymous responses. No raw messages — only aggregate patterns.',
                          style: TextStyle(
                            color: AppColors.textLight.withValues(alpha: 0.75),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Choose a category',
                  style: TextStyle(
                    color: AppColors.textLight.withValues(alpha: 0.6),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── Category grid ─────────────────────────────────────────────
              Expanded(
                child: _isLoadingQuestions
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.accentGreen))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.35,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _categories.length,
                        itemBuilder: (_, i) {
                          final cat = _categories[i];
                          final name = cat['name'] as String;
                          final color = cat['color'] as Color;
                          final icon = cat['icon'] as IconData;
                          final selected = _selectedCategory == name;

                          return GestureDetector(
                            onTap: () {
                              Haptic.selection();
                              setState(() => _selectedCategory = name);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              decoration: BoxDecoration(
                                color: selected
                                    ? color.withValues(alpha: 0.18)
                                    : AppColors.cardBackground
                                        .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected
                                      ? color.withValues(alpha: 0.7)
                                      : AppColors.cardBackground
                                          .withValues(alpha: 0.5),
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(icon,
                                      color: selected
                                          ? color
                                          : AppColors.textLight
                                              .withValues(alpha: 0.4),
                                      size: 28),
                                  const SizedBox(height: 8),
                                  Text(
                                    name,
                                    style: TextStyle(
                                      color: selected
                                          ? AppColors.textLight
                                          : AppColors.textLight
                                              .withValues(alpha: 0.6),
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // ── Create button ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: ElevatedButton(
                  onPressed: (_isCreating || _selectedCategory == null)
                      ? null
                      : _createPool,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF38D9C0),
                    disabledBackgroundColor:
                        AppColors.cardBackground.withValues(alpha: 0.4),
                    foregroundColor: AppColors.primaryDark,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _isCreating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.primaryDark),
                        )
                      : Text(
                          _selectedCategory == null
                              ? 'Select a category above'
                              : 'Create Pool — $_selectedCategory',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Success bottom sheet ──────────────────────────────────────────────────────
class _SuccessSheet extends StatelessWidget {
  final String category;
  final String shareLink;
  final String token;
  final VoidCallback onDone;

  const _SuccessSheet({
    required this.category,
    required this.shareLink,
    required this.token,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
            color: const Color(0xFF38D9C0).withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFF38D9C0).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: Color(0xFF38D9C0), size: 36),
          ),
          const SizedBox(height: 20),
          const Text(
            'Pool Created!',
            style: TextStyle(
                color: AppColors.textLight,
                fontSize: 22,
                fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Share the link below to collect anonymous $category feedback. Results unlock after 5 responses.',
            style: TextStyle(
                color: AppColors.textLight.withValues(alpha: 0.7),
                fontSize: 13,
                height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: shareLink));
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Link copied!')));
            },
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.primaryDark.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFF38D9C0).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      shareLink,
                      style: TextStyle(
                          color: const Color(0xFF38D9C0),
                          fontSize: 12,
                          fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.copy_rounded,
                      color: Color(0xFF38D9C0), size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onDone,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF38D9C0),
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Done',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
