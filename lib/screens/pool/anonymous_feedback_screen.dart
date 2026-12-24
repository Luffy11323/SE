// lib/screens/pool/anonymous_feedback_screen.dart
// Supabase-backend-powered anonymous feedback form (NO Firebase).
// Loads non-private pool metadata via GET /pool/{token}
// Submits anonymously via POST /pool/{token}/submit

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:self_evaluator/config/app_config.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';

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

class _AnonymousFeedbackScreenState extends State<AnonymousFeedbackScreen> {
  String _category = 'Character Growth';
  Map<String, String> _questions = {};
  final Map<String, int> _answers = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _error;

  String get _token =>
      widget.shareToken.isNotEmpty ? widget.shareToken : widget.poolId;

  @override
  void initState() {
    super.initState();
    _loadPool();
  }

  Future<void> _loadPool() async {
    try {
      final res = await http
          .get(Uri.parse('${AppConfig.backendUrl}/pool/$_token'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawTexts = data['question_texts'];
        final Map<String, String> parsed = {};
        if (rawTexts is Map && rawTexts.isNotEmpty) {
          rawTexts.forEach((k, v) => parsed[k.toString()] = v.toString());
        } else {
          final ids = List<String>.from(data['question_ids'] ?? []);
          for (final id in ids) {
            parsed[id] = 'How consistently do you observe this trait? ($id)';
          }
        }
        if (mounted) {
          setState(() {
            _category = data['category'] as String? ?? 'Character Growth';
            _questions = parsed.isNotEmpty
                ? parsed
                : const {
                    'q1': 'Gentle speech in difficult moments',
                    'q2': 'Listening patiently before responding',
                    'q3': 'Keeping promises and commitments',
                  };
            _isLoading = false;
          });
        }
        return;
      }
      setState(() {
        _error = 'This feedback link could not be found or has expired.';
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not reach the feedback server right now.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_answers.length < _questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please rate every question first.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    Haptic.selection();

    try {
      final res = await http
          .post(
            Uri.parse('${AppConfig.backendUrl}/pool/$_token/submit'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'answers': _answers}),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        if (mounted) setState(() => _submitted = true);
        return;
      }
      throw Exception('HTTP ${res.statusCode}');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit right now. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: IslamicPatternBackground(
        topHeight: 150,
        bottomHeight: 150,
        opacity: 0.075,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: AppColors.textLight),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Anonymous Feedback',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                          Text(
                            _category,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.accentTeal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.accentTeal),
                      )
                    : _submitted
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(28),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle_outline_rounded,
                                      color: AppColors.accentGreen, size: 56),
                                  SizedBox(height: 16),
                                  Text(
                                    'JazakAllah Khair',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Your anonymous response was saved. Only group averages will ever be shown.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _error != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(28),
                                  child: Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary),
                                  ),
                                ),
                              )
                            : ListView(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 12, 20, 28),
                                children: [
                                  ..._questions.entries.map((entry) {
                                    final selected = _answers[entry.key];
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 14),
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: AppColors.cardBackground,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                            color: AppColors.cardBorder),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry.value,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textLight,
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Row(
                                            children: List.generate(5, (i) {
                                              final score = i + 1;
                                              final isSel = selected == score;
                                              return Expanded(
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                          horizontal: 3),
                                                  child: InkWell(
                                                    onTap: () => setState(() =>
                                                        _answers[entry.key] =
                                                            score),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    child: Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: 11),
                                                      alignment:
                                                          Alignment.center,
                                                      decoration: BoxDecoration(
                                                        color: isSel
                                                            ? AppColors
                                                                .accentTeal
                                                                .withValues(
                                                                    alpha: 0.22)
                                                            : const Color(
                                                                0xFF10141C),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                        border: Border.all(
                                                          color: isSel
                                                              ? AppColors
                                                                  .accentTeal
                                                              : AppColors
                                                                  .cardBorder,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        '$score',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: isSel
                                                              ? AppColors
                                                                  .accentTeal
                                                              : AppColors
                                                                  .textLight,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 52,
                                    child: ElevatedButton(
                                      onPressed: _isSubmitting ? null : _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.accentTeal,
                                        foregroundColor: AppColors.textDark,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(26),
                                        ),
                                      ),
                                      child: Text(
                                        _isSubmitting
                                            ? 'Sending…'
                                            : 'Submit anonymously',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15.5,
                                        ),
                                      ),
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
