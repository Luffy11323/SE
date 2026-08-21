// lib/screens/self_eval/mcq_session_screen.dart
// Engine 2 — Life Category Deep-Dive MCQ Session
// Calls POST /chat to start journey and submit batched answers.
// Reads MCQs from the response (current_mcqs) — NO direct Supabase reads during session.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// ─── local model for a single MCQ as returned by /chat ────────────────────────
class _MCQ {
  final String id;
  final String question;
  final List<String> options;
  int? selectedIndex; // null = unanswered

  _MCQ({required this.id, required this.question, required this.options});

  factory _MCQ.fromMap(Map<String, dynamic> m) => _MCQ(
        id: m['id'] as String? ?? m['question_num']?.toString() ?? '',
        question: m['question'] as String? ?? '',
        options: List<String>.from(
          m['options'] as List? ??
              ['Always', 'Often', 'Sometimes', 'Rarely', 'Never'],
        ),
      );

  // Score map aligned with backend SCORE_MAP
  static const _scoreMap = {
    'Always': 5,
    'Often': 4,
    'Sometimes': 3,
    'Rarely': 2,
    'Never': 1,
  };

  Map<String, dynamic> toAnswer(int questionNum) => {
        'question_num': questionNum,
        'answer': options[selectedIndex!],
        'score': _scoreMap[options[selectedIndex!]] ?? 3,
      };
}

// ─── Screen ────────────────────────────────────────────────────────────────────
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

class _MCQSessionScreenState extends State<MCQSessionScreen>
    with TickerProviderStateMixin {
  static const _baseUrl = 'https://frnklnwrld-Me.hf.space';

  final supabase = Supabase.instance.client;
  late final String _userId =
      supabase.auth.currentUser?.id ?? 'anonymous';

  // Session state
  List<_MCQ> _mcqs = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String _statusLabel = '';
  String _voiceAnswer = '';
  String? _progressNote;
  Map<String, dynamic>? _cumulativeSummary;
  bool _sessionComplete = false;

  // All answered MCQs across batches (for the summary screen)
  final List<Map<String, dynamic>> _allAnswers = [];

  // Animations
  late AnimationController _cardCtrl;
  late AnimationController _fadeCtrl;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _fadeAnim;

  // Selected option highlight state (resets per question)
  int? _pendingSelection;

  @override
  void initState() {
    super.initState();

    _cardCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));

    _cardFade =
        CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic);
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));
    _fadeAnim =
        CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);

    _startSession();
  }

  @override
  void dispose() {
    _cardCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ─── API ──────────────────────────────────────────────────────────────────

  Future<void> _startSession() async {
    setState(() {
      _isLoading = true;
      _statusLabel = 'Preparing your journey...';
    });

    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': 'start journey',
          'user_id': _userId,
          'category': widget.category,
        }),
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _handleResponse(data);
      } else {
        _showError('Could not start session (${res.statusCode})');
      }
    } catch (e) {
      debugPrint('Start session error: $e');
      if (mounted) _showError('Connection failed. Check your network.');
    }
  }

  Future<void> _submitBatch() async {
    // Build answers list for all answered MCQs in this batch
    final answers = <Map<String, dynamic>>[];
    for (int i = 0; i < _mcqs.length; i++) {
      final mcq = _mcqs[i];
      if (mcq.selectedIndex != null) {
        answers.add(mcq.toAnswer(i + 1 + _allAnswers.length));
      }
    }

    if (answers.isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _statusLabel = 'Processing your answers...';
    });

    Haptic.success();

    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': 'submitting answers',
          'user_id': _userId,
          'category': widget.category,
          'answers': answers,
        }),
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _allAnswers.addAll(answers);
        _handleResponse(data);
      } else {
        setState(() => _isSubmitting = false);
        _showError('Submission failed (${res.statusCode})');
      }
    } catch (e) {
      debugPrint('Submit error: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Connection failed. Please try again.');
      }
    }
  }

  void _handleResponse(Map<String, dynamic> data) {
    final status = data['status'] as String? ?? '';
    final rawMcqs =
        (data['current_mcqs'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final mcqs = rawMcqs.map(_MCQ.fromMap).toList();

    setState(() {
      _isLoading = false;
      _isSubmitting = false;
      _voiceAnswer = data['voice_answer'] as String? ?? '';
      _progressNote =
          (data['cumulative_summary'] as Map?)?['progress_note'] as String?;
      _cumulativeSummary = data['cumulative_summary'] as Map<String, dynamic>?;

      if (status == 'session_complete') {
        _sessionComplete = true;
        _mcqs = [];
      } else {
        _sessionComplete = false;
        _mcqs = mcqs;
        _currentIndex = 0;
        _pendingSelection = null;
      }
    });

    _cardCtrl.forward(from: 0);
    _fadeCtrl.forward(from: 0);

    if (_sessionComplete) {
      Future.delayed(const Duration(milliseconds: 400), _goToSummary);
    }
  }

  void _selectOption(int optionIndex) {
    if (_isSubmitting) return;
    Haptic.selection();

    setState(() {
      _mcqs[_currentIndex].selectedIndex = optionIndex;
      _pendingSelection = optionIndex;
    });

    // Auto-advance after a brief visual confirmation delay
    Future.delayed(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      if (_currentIndex < _mcqs.length - 1) {
        setState(() {
          _currentIndex++;
          _pendingSelection = null;
        });
        _cardCtrl.forward(from: 0);
      } else {
        // All questions in this batch answered — submit
        _submitBatch();
      }
    });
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

  void _showError(String msg) {
    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: Colors.redAccent,
      action: SnackBarAction(
        label: 'Retry',
        textColor: AppColors.accentGreen,
        onPressed: _startSession,
      ),
    ));
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            if (!_isLoading && _mcqs.isNotEmpty) _buildProgressBar(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final answeredCount = _allAnswers.length + _currentIndex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textLight, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.category,
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!_isLoading && _mcqs.isNotEmpty)
                  Text(
                    'Q${_currentIndex + 1} of ${_mcqs.length}  •  $answeredCount done total',
                    style: TextStyle(
                      color: AppColors.textLight.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          // Category colour dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.accentGreen,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentGreen.withValues(alpha: 0.5),
                  blurRadius: 6,
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    final total = _mcqs.length;
    final done = _currentIndex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: total > 0 ? done / total : 0,
          minHeight: 6,
          backgroundColor: AppColors.cardBackground,
          valueColor:
              const AlwaysStoppedAnimation<Color>(AppColors.accentGreen),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return _buildLoading();
    if (_isSubmitting) return _buildSubmitting();
    if (_sessionComplete) return _buildCompletionSplash();
    if (_mcqs.isEmpty) return _buildNoQuestions();
    return _buildQuestion(_mcqs[_currentIndex]);
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              color: AppColors.accentGreen,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _statusLabel.isEmpty
                ? 'Generating your questions...'
                : _statusLabel,
            style: TextStyle(
              color: AppColors.textLight.withValues(alpha: 0.8),
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Engine 2 · ${widget.category}',
            style: TextStyle(
              color: AppColors.accentGreen.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitting() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_rounded,
              color: AppColors.accentGreen, size: 48),
          const SizedBox(height: 20),
          Text(
            'Saving your answers...',
            style: TextStyle(
              color: AppColors.textLight,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (_progressNote != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                _progressNote!,
                style: TextStyle(
                  color: AppColors.textLight.withValues(alpha: 0.6),
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCompletionSplash() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.accentGreen.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: AppColors.accentGreen, size: 52),
              ),
              const SizedBox(height: 28),
              const Text(
                'Session Complete!',
                style: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                _voiceAnswer.isNotEmpty
                    ? _voiceAnswer
                    : 'Alhamdulillah, your ${widget.category} journey is recorded.',
                style: TextStyle(
                  color: AppColors.textLight.withValues(alpha: 0.75),
                  fontSize: 15,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                'Taking you to your summary...',
                style: TextStyle(
                  color: AppColors.accentGreen.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoQuestions() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.psychology_rounded,
                color: AppColors.accentGreen, size: 56),
            const SizedBox(height: 24),
            const Text(
              'No questions yet',
              style: TextStyle(
                  color: AppColors.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              'The AI is generating personalised questions for ${widget.category}.',
              style: TextStyle(
                  color: AppColors.textLight.withValues(alpha: 0.6),
                  fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _startSession,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentGreen,
                foregroundColor: AppColors.primaryDark,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion(_MCQ mcq) {
    return FadeTransition(
      opacity: _cardFade,
      child: SlideTransition(
        position: _cardSlide,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── AI voice hint (if present) ─────────────────────────────
              if (_voiceAnswer.isNotEmpty && _allAnswers.isEmpty)
                _buildVoiceHint(),

              const SizedBox(height: 16),

              // ── Question card ──────────────────────────────────────────
              _buildQuestionCard(mcq),

              const SizedBox(height: 24),

              // ── Option buttons ─────────────────────────────────────────
              ...mcq.options.asMap().entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildOptionTile(mcq, e.key, e.value),
                    ),
                  ),

              // ── Progress note ──────────────────────────────────────────
              if (_progressNote != null) ...[
                const SizedBox(height: 16),
                _buildProgressNote(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceHint() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accentGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.accentGreen.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_rounded,
              color: AppColors.accentGreen, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _voiceAnswer,
              style: TextStyle(
                color: AppColors.textLight.withValues(alpha: 0.8),
                fontSize: 13,
                height: 1.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(_MCQ mcq) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.accentGreen.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentGreen.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accentGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Q ${_currentIndex + 1}  ·  ${widget.category}',
              style: TextStyle(
                color: AppColors.accentGreen,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            mcq.question,
            style: const TextStyle(
              color: AppColors.textLight,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.55,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(_MCQ mcq, int index, String label) {
    final isSelected = mcq.selectedIndex == index;
    final isPending = _pendingSelection == index;

    // Colour gradient based on option position (frequency scale)
    final optionColors = [
      const Color(0xFF00FF80), // Always — vivid green
      const Color(0xFF7BFF9A), // Often — light green
      const Color(0xFFFFB347), // Sometimes — amber
      const Color(0xFFFF8A80), // Rarely — coral
      const Color(0xFFEF5350), // Never — red
    ];
    final accent =
        index < optionColors.length ? optionColors[index] : AppColors.accentGreen;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isSelected || isPending
            ? accent.withValues(alpha: 0.18)
            : AppColors.cardBackground.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected || isPending
              ? accent.withValues(alpha: 0.7)
              : AppColors.cardBackground.withValues(alpha: 0.6),
          width: isSelected || isPending ? 1.8 : 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _selectOption(index),
          splashColor: accent.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                // Circle indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isSelected || isPending
                        ? accent.withValues(alpha: 0.2)
                        : AppColors.primaryDark.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected || isPending
                          ? accent
                          : AppColors.textLight.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isSelected || isPending
                        ? Icon(Icons.check_rounded, color: accent, size: 18)
                        : Text(
                            String.fromCharCode(65 + index), // A B C D E
                            style: TextStyle(
                              color: AppColors.textLight.withValues(alpha: 0.6),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected || isPending
                          ? AppColors.textLight
                          : AppColors.textLight.withValues(alpha: 0.85),
                      fontSize: 15,
                      fontWeight: isSelected || isPending
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
                if (isSelected || isPending)
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: Colors.amber.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_rounded, color: Colors.amber, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _progressNote!,
              style: TextStyle(
                color: AppColors.textLight.withValues(alpha: 0.75),
                fontSize: 12,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}