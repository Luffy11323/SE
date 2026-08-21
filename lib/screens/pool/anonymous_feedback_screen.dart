// lib/screens/pool/anonymous_feedback_screen.dart
// Engine 3 — Anonymous feedback submission form.
// Shown when a respondent opens a share link (pool token).
// Writes to Firestore feedbackPools/{poolId}/submissions — fully anonymous.
// No raw answers are displayed back to the pool owner — only aggregates.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:vibration/vibration.dart';

class AnonymousFeedbackScreen extends StatefulWidget {
  final String poolId;
  final String shareToken;

  const AnonymousFeedbackScreen({
    super.key,
    required this.poolId,
    required this.shareToken,
  });

  @override
  State<AnonymousFeedbackScreen> createState() =>
      _AnonymousFeedbackScreenState();
}

class _AnonymousFeedbackScreenState extends State<AnonymousFeedbackScreen>
    with SingleTickerProviderStateMixin {
  // Pool metadata loaded from Firestore
  String _category = '';
  List<String> _questionIds = [];
  bool _isLoadingPool = true;

  // Answers: questionId → score (1–5)
  final Map<String, int?> _answers = {};
  final _textController = TextEditingController();
  bool _isSubmitting = false;
  bool _submitted = false;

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
    _loadPool();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadPool() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('feedbackPools')
          .doc(widget.poolId)
          .get();

      if (!doc.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Pool not found or expired.')));
          Navigator.pop(context);
        }
        return;
      }

      final data = doc.data()!;
      final ids = List<String>.from(data['selectedQuestionIds'] ?? []);

      setState(() {
        _category = data['category'] as String? ?? 'General';
        _questionIds = ids;
        for (final id in ids) {
          _answers[id] = null;
        }
        _isLoadingPool = false;
      });
    } catch (e) {
      debugPrint('Load pool error: $e');
      if (mounted) setState(() => _isLoadingPool = false);
    }
  }

  bool get _allAnswered => _answers.values.every((v) => v != null);

  Future<void> _submit() async {
    if (!_allAnswered) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please rate all questions before submitting.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    Haptic.selection();

    try {
      await FirebaseFirestore.instance
          .collection('feedbackPools/${widget.poolId}/submissions')
          .add({
        'answers': _answers,
        'textFeedback': _textController.text.trim().isEmpty
            ? null
            : _textController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        // No user ID stored — fully anonymous
      });

      Vibration.vibrate(pattern: [0, 100, 50, 100]);
      Haptic.success();

      if (mounted) setState(() => _submitted = true);
    } catch (e) {
      Haptic.error();
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission failed: $e'),
            action: SnackBarAction(
                label: 'Retry',
                textColor: AppColors.accentGreen,
                onPressed: _submit),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) return _buildThanks();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (_answers.values.any((v) => v != null)) {
          final exit = await _confirmExit();
          if (exit == true && mounted) nav.pop();
        } else {
          nav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(child: _isLoadingPool ? _buildLoading() : _buildForm()),
                if (!_isLoadingPool) _buildSubmitBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close_rounded,
                color: AppColors.textLight, size: 22),
            onPressed: () async {
              if (_answers.values.any((v) => v != null)) {
                final exit = await _confirmExit();
                if (exit == true && mounted) Navigator.pop(context);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Anonymous Feedback',
                  style: TextStyle(
                      color: AppColors.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w700),
                ),
                if (_category.isNotEmpty)
                  Text(
                    _category,
                    style: TextStyle(
                        color: AppColors.textLight.withValues(alpha: 0.5),
                        fontSize: 12),
                  ),
              ],
            ),
          ),
          // Privacy badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF38D9C0).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: const Color(0xFF38D9C0).withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined,
                    color: Color(0xFF38D9C0), size: 13),
                SizedBox(width: 4),
                Text('100% Anonymous',
                    style: TextStyle(
                        color: Color(0xFF38D9C0),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
        child: CircularProgressIndicator(color: AppColors.accentGreen));
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF38D9C0).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFF38D9C0).withValues(alpha: 0.2)),
            ),
            child: Text(
              'Your responses are 100% anonymous. The pool owner will only see aggregated patterns — never your individual answers.',
              style: TextStyle(
                  color: AppColors.textLight.withValues(alpha: 0.7),
                  fontSize: 12,
                  height: 1.5),
            ),
          ),

          const SizedBox(height: 20),

          // Questions
          if (_questionIds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No questions found for this pool.',
                  style: TextStyle(
                      color: AppColors.textLight.withValues(alpha: 0.5)),
                ),
              ),
            )
          else
            ..._questionIds.asMap().entries.map((entry) {
              final i = entry.key;
              final qId = entry.value;
              return _buildScoreCard(i + 1, qId);
            }),

          const SizedBox(height: 16),

          // Optional text feedback
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardBackground.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: AppColors.cardBackground.withValues(alpha: 0.7)),
            ),
            child: TextField(
              controller: _textController,
              maxLines: 3,
              style: const TextStyle(color: AppColors.textLight, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Add a note (optional) — stays anonymous',
                hintStyle: TextStyle(
                    color: AppColors.textLight.withValues(alpha: 0.3),
                    fontSize: 13),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),

          const SizedBox(height: 100), // space for submit bar
        ],
      ),
    );
  }

  Widget _buildScoreCard(int num, String qId) {
    final selected = _answers[qId];

    // Score labels
    const labels = {1: 'Never', 2: 'Rarely', 3: 'Sometimes', 4: 'Often', 5: 'Always'};
    final scoreColors = {
      1: const Color(0xFFEF5350),
      2: const Color(0xFFFF8A80),
      3: const Color(0xFFFFB347),
      4: const Color(0xFF7BFF9A),
      5: const Color(0xFF00FF80),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected != null
              ? (scoreColors[selected] ?? AppColors.accentGreen)
                  .withValues(alpha: 0.4)
              : AppColors.cardBackground.withValues(alpha: 0.7),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question label (qId used as display text since questions are loaded by ID in real use)
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.accentGreen.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('$num',
                      style: const TextStyle(
                          color: AppColors.accentGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  qId, // In full implementation, lookup question text by ID
                  style: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.4),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Score buttons
          Row(
            children: [1, 2, 3, 4, 5].map((score) {
              final isSelected = selected == score;
              final color = scoreColors[score] ?? AppColors.accentGreen;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    Haptic.selection();
                    setState(() => _answers[qId] = score);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? color.withValues(alpha: 0.2)
                          : AppColors.primaryDark.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? color.withValues(alpha: 0.7)
                            : AppColors.textLight.withValues(alpha: 0.1),
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '$score',
                          style: TextStyle(
                            color: isSelected
                                ? color
                                : AppColors.textLight.withValues(alpha: 0.5),
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w400,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          labels[score] ?? '',
                          style: TextStyle(
                            color: isSelected
                                ? color.withValues(alpha: 0.8)
                                : AppColors.textLight.withValues(alpha: 0.3),
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitBar() {
    final answeredCount = _answers.values.where((v) => v != null).length;
    final total = _questionIds.length;
    final progress = total > 0 ? answeredCount / total : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        children: [
          // Mini progress
          if (total > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$answeredCount / $total answered',
                  style: TextStyle(
                      color: AppColors.textLight.withValues(alpha: 0.5),
                      fontSize: 12),
                ),
                Text(
                  _allAnswered ? 'Ready to submit ✓' : 'Answer all to submit',
                  style: TextStyle(
                      color: _allAnswered
                          ? AppColors.accentGreen
                          : AppColors.textLight.withValues(alpha: 0.4),
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: AppColors.cardBackground,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.accentGreen),
              ),
            ),
            const SizedBox(height: 12),
          ],
          ElevatedButton(
            onPressed: (_isSubmitting || !_allAnswered) ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGreen,
              disabledBackgroundColor:
                  AppColors.cardBackground.withValues(alpha: 0.3),
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: AppColors.primaryDark))
                : const Text('Submit Anonymously',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildThanks() {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.accentGreen.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: AppColors.accentGreen, size: 48),
              ),
              const SizedBox(height: 28),
              const Text(
                'JazakAllah Khair!',
                style: TextStyle(
                    color: AppColors.textLight,
                    fontSize: 26,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                'Your anonymous feedback has been submitted. The pool owner will only see aggregated patterns once enough responses are collected.',
                style: TextStyle(
                    color: AppColors.textLight.withValues(alpha: 0.65),
                    fontSize: 14,
                    height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textLight,
                  side: BorderSide(
                      color: AppColors.textLight.withValues(alpha: 0.25)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _confirmExit() {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Discard Feedback?',
            style: TextStyle(color: AppColors.textLight)),
        content: Text(
          'Your answers will be lost.',
          style: TextStyle(color: AppColors.textLight.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Keep Editing',
                style: TextStyle(
                    color: AppColors.textLight.withValues(alpha: 0.7))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
