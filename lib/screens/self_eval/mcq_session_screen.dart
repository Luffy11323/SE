// lib/screens/self_eval/mcq_session_screen.dart
// Redesigned Journeys MCQ Session screen matching the Self Evaluator UI mockup:
// - Top bar: back arrow, "Journeys" + violet category subtitle, circular X-of-Y ring
// - Progress card: category pill, violet linear bar, "Question X of Y"
// - Violet-glow question card with stacked Never → Always rounded buttons
// - "Kind Summary" card at bottom with gentle encouragement & weekly action
// - Uses Supabase Auth UID via AppIdentity.uid() (never shared 'anonymous')

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:self_evaluator/config/app_config.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:self_evaluator/utils/user_identity.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';

class _MCQ {
  final String id;
  final String question;
  final List<String> options;
  int? selectedIndex;

  _MCQ({required this.id, required this.question, required this.options});

  factory _MCQ.fromMap(Map<String, dynamic> m) => _MCQ(
        id: m['id'] as String? ?? m['question_num']?.toString() ?? '',
        question: m['question'] as String? ?? '',
        options: List<String>.from(
          m['options'] as List? ??
              ['Never', 'Rarely', 'Sometimes', 'Often', 'Always'],
        ),
      );

  static const _scoreMap = {
    'Never': 1,
    'Rarely': 2,
    'Sometimes': 3,
    'Often': 4,
    'Always': 5,
  };

  Map<String, dynamic> toAnswer(int questionNum) => {
        'question_num': questionNum,
        'answer': options[selectedIndex!],
        'score': _scoreMap[options[selectedIndex!]] ?? 3,
      };
}

class MCQSessionScreen extends StatefulWidget {
  final String category;
  final bool isNewSession;
  final String? sessionId;

  const MCQSessionScreen({
    super.key,
    required this.category,
    this.isNewSession = true,
    this.sessionId,
  });

  @override
  State<MCQSessionScreen> createState() => _MCQSessionScreenState();
}

class _MCQSessionScreenState extends State<MCQSessionScreen> {
  static String get _baseUrl => AppConfig.backendUrl;

  List<_MCQ> _mcqs = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _progressNote;
  int? _pendingSelection;
  final List<Map<String, dynamic>> _allAnswers = [];

  @override
  void initState() {
    super.initState();
    _startSession();
  }

  Future<void> _startSession() async {
    setState(() => _isLoading = true);

    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: AppIdentity.authHeaders(),
            body: jsonEncode({
              'message': 'start journey',
              'category': widget.category,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _handleResponse(data);
        return;
      }
    } catch (e) {
      debugPrint('MCQ start error: $e');
    }

    if (!mounted) return;
    // Graceful local fallback so users can still test the journey UI offline
    setState(() {
      _isLoading = false;
      _mcqs = [
        _MCQ(
          id: 'local_1',
          question:
              'When faced with an unexpected delay or frustration, how often do you maintain composure and remember Allah?',
          options: const ['Never', 'Rarely', 'Sometimes', 'Often', 'Always'],
        ),
        _MCQ(
          id: 'local_2',
          question:
              'How often do you pause before responding when someone speaks harshly to you?',
          options: const ['Never', 'Rarely', 'Sometimes', 'Often', 'Always'],
        ),
        _MCQ(
          id: 'local_3',
          question:
              'How often do you make sincere dua when feeling overwhelmed?',
          options: const ['Never', 'Rarely', 'Sometimes', 'Often', 'Always'],
        ),
      ];
      _progressNote = 'Pause for three breaths when frustration arises.';
    });
  }

  void _handleResponse(Map<String, dynamic> data) {
    final status = data['status'] as String? ?? '';
    final rawMcqs =
        (data['current_mcqs'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final mcqs = rawMcqs.map(_MCQ.fromMap).toList();

    setState(() {
      _isLoading = false;
      _isSubmitting = false;
      _progressNote =
          (data['cumulative_summary'] as Map?)?['progress_note'] as String?;

      if (status == 'session_complete') {
        _mcqs = [];
        _goToSummary();
      } else {
        _mcqs = mcqs;
        _currentIndex = 0;
        _pendingSelection = null;
      }
    });
  }

  void _selectOption(int optionIndex) {
    if (_isSubmitting || _mcqs.isEmpty) return;
    Haptic.selection();

    setState(() {
      _mcqs[_currentIndex].selectedIndex = optionIndex;
      _pendingSelection = optionIndex;
    });

    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      if (_currentIndex < _mcqs.length - 1) {
        setState(() {
          _currentIndex++;
          _pendingSelection = null;
        });
      } else {
        _submitBatch();
      }
    });
  }

  Future<void> _submitBatch() async {
    final answers = <Map<String, dynamic>>[];
    for (int i = 0; i < _mcqs.length; i++) {
      final mcq = _mcqs[i];
      if (mcq.selectedIndex != null) {
        answers.add(mcq.toAnswer(i + 1 + _allAnswers.length));
      }
    }
    if (answers.isEmpty) return;

    _allAnswers.addAll(answers);
    setState(() => _isSubmitting = true);

    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: AppIdentity.authHeaders(),
            body: jsonEncode({
              'message': 'submitting answers',
              'category': widget.category,
              'answers': answers,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _handleResponse(data);
        return;
      }
    } catch (e) {
      debugPrint('MCQ submit error: $e');
    }

    if (mounted) _goToSummary();
  }

  void _goToSummary() {
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.reflectionSummary,
      arguments: {
        'answers': Map.fromEntries(
          _allAnswers.asMap().entries.map(
                (e) => MapEntry('Q${e.key + 1}', e.value['score'] as int),
              ),
        ),
        'startedAt': DateTime.now(),
        'category': widget.category,
        'isMCQMode': true,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _mcqs.isEmpty ? 12 : _mcqs.length;
    final current = _mcqs.isEmpty ? 1 : (_currentIndex + 1);
    final progress = (current / total).clamp(0.0, 1.0);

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
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Journeys',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.category,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.accentViolet,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 3.5,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.12),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accentViolet,
                            ),
                          ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$current',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textLight,
                                  height: 1,
                                ),
                              ),
                              Text(
                                'of $total',
                                style: const TextStyle(
                                  fontSize: 8.5,
                                  color: AppColors.textSecondary,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),

              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accentViolet,
                        ),
                      )
                    : _mcqs.isEmpty
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.accentViolet,
                            ),
                          )
                        : ListView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                            children: [
                              // ── Progress card ───────────────────────────
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground
                                      .withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(18),
                                  border:
                                      Border.all(color: AppColors.cardBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        widget.category,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textLight,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 7,
                                        backgroundColor: Colors.white
                                            .withValues(alpha: 0.08),
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                          AppColors.accentViolet,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Question $current of $total',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // ── Question card (violet glow border) ──────
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground
                                      .withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.accentViolet
                                        .withValues(alpha: 0.55),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accentViolet
                                          .withValues(alpha: 0.16),
                                      blurRadius: 18,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _mcqs[_currentIndex].question,
                                      style: const TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.4,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    ...List.generate(
                                      _mcqs[_currentIndex].options.length,
                                      (i) {
                                        final label =
                                            _mcqs[_currentIndex].options[i];
                                        final selected =
                                            _pendingSelection == i;
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: InkWell(
                                            onTap: () => _selectOption(i),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Container(
                                              width: double.infinity,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 18,
                                                vertical: 15,
                                              ),
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? AppColors.accentViolet
                                                        .withValues(alpha: 0.22)
                                                    : const Color(0xFF10141C),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: selected
                                                      ? AppColors.accentViolet
                                                      : Colors.white.withValues(
                                                          alpha: 0.08,
                                                        ),
                                                ),
                                              ),
                                              child: Text(
                                                label,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: AppColors.textLight,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // ── Kind Summary card ───────────────────────
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.cardBackground
                                      .withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.accentViolet
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Kind Summary',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Growth is a gentle journey, not a scorecard.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFFB5BDC9),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.45,
                                          color: Color(0xFFB5BDC9),
                                        ),
                                        children: [
                                          const TextSpan(
                                            text: "This week's action: ",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textLight,
                                            ),
                                          ),
                                          TextSpan(
                                            text: _progressNote ??
                                                'Pause for three breaths when frustration arises.',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
