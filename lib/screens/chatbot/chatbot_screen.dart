// lib/screens/chatbot/chatbot_screen.dart
// Redesigned Daily Check-in screen matching the Self Evaluator UI mockup:
// - Top bar: back arrow, "Daily check-in" + emerald dot "Private session", calendar icon
// - Gold-bordered "Verified verse" card (Surah Al-Hashr 59:18 fallback)
// - Clean dark chat bubbles + "Report this question" pill button (Play Store safety)
// - Rounded input pill "Reflect honestly or speak..." + circular emerald mic/send button
// - Uses Supabase Auth UID via AppIdentity.uid() (never shared 'anonymous')

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:self_evaluator/config/app_config.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';
import 'package:self_evaluator/utils/user_identity.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';

class ChatMessage {
  final bool isBot;
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.isBot,
    required this.content,
    required this.timestamp,
  });
}

class ChatbotScreen extends StatefulWidget {
  final String? initialCategory;
  final bool embedded;

  const ChatbotScreen({
    super.key,
    this.initialCategory,
    this.embedded = false,
  });

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static String get _chatEndpoint => '${AppConfig.backendUrl}/chat';

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  final SupabaseClient _supabase = Supabase.instance.client;
  late final String _userId = AppIdentity.uid();

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _speechInitialized = false;
  bool _isListening = false;
  bool _isTyping = false;
  String _liveTranscription = '';
  bool _hasText = false;

  // Verified verse shown at top (static scholar-checked fallback until API keys are live)
  final String _verseText =
      '“And let every soul look to what it has put forth for tomorrow — and fear Allah. Indeed, Allah is Acquainted with what you do.”';
  final String _verseRef = 'Surah Al-Hashr 59:18';

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      final hasText = _textController.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);
    });
    _initSpeechAndTts();
    _loadInitialHistory();
  }

  Future<void> _initSpeechAndTts() async {
    try {
      _speechInitialized = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _stopListening();
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _isListening = false);
          }
        },
      );
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.55);
    } catch (e) {
      debugPrint('Voice init error: $e');
    }
  }

  Future<void> _loadInitialHistory() async {
    // Seed a calm opening prompt when starting fresh
    if (_userId.isEmpty) {
      setState(() {
        _messages.add(ChatMessage(
          isBot: true,
          content:
              'How did you handle moments of impatience today? Was there a time you felt tested?',
          timestamp: DateTime.now(),
        ));
      });
      return;
    }

    try {
      final response = await _supabase
          .from('chat_history')
          .select()
          .eq('user_id', _userId)
          .order('happened_at', ascending: true)
          .limit(30);

      if (!mounted) return;
      if (response.isNotEmpty) {
        setState(() {
          _messages
            ..clear()
            ..addAll(response.map((row) => ChatMessage(
                  isBot: row['message_type'] == 'bot',
                  content: (row['content'] ?? '').toString(),
                  timestamp: DateTime.tryParse(
                        (row['happened_at'] ?? '').toString(),
                      ) ??
                      DateTime.now(),
                )));
        });
        _scrollToBottom(animate: false);
        return;
      }
    } catch (e) {
      debugPrint('Load history error: $e');
    }

    if (mounted && _messages.isEmpty) {
      setState(() {
        _messages.add(ChatMessage(
          isBot: true,
          content:
              'How did you handle moments of impatience today? Was there a time you felt tested?',
          timestamp: DateTime.now(),
        ));
      });
    }
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
      return;
    }
    if (!_speechInitialized) {
      _showSnack('Microphone is not ready yet. Please try again.');
      return;
    }

    Haptic.selection();
    setState(() {
      _isListening = true;
      _liveTranscription = '';
    });

    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _liveTranscription = result.recognizedWords;
          _textController.text = _liveTranscription;
        });
        if (result.finalResult && _liveTranscription.trim().isNotEmpty) {
          _stopListening();
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
    );
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  Future<void> _sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (_userId.isEmpty) {
      _showSnack('Please sign in to save your private reflection.');
      return;
    }

    Haptic.selection();
    setState(() {
      _messages.add(ChatMessage(
        isBot: false,
        content: trimmed,
        timestamp: DateTime.now(),
      ));
      _textController.clear();
      _liveTranscription = '';
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final apiResponse = await http
          .post(
            Uri.parse(_chatEndpoint),
            headers: AppIdentity.authHeaders(),
            body: jsonEncode({
              'message': trimmed,
              'category': widget.initialCategory ?? 'General',
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (apiResponse.statusCode == 200) {
        final data = jsonDecode(apiResponse.body) as Map<String, dynamic>;
        final botContent = (data['voice_answer'] as String?) ??
            'Thank you for reflecting honestly. Take a calm breath and notice one small step for tomorrow.';

        if (!mounted) return;
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            isBot: true,
            content: botContent,
            timestamp: DateTime.now(),
          ));
        });
        _scrollToBottom();

        try {
          await _supabase.from('chat_history').insert([
            {
              'user_id': _userId,
              'message_type': 'user',
              'content': trimmed,
              'category_context': widget.initialCategory ?? 'General',
              'happened_at': DateTime.now().toUtc().toIso8601String(),
            },
            {
              'user_id': _userId,
              'message_type': 'bot',
              'content': botContent,
              'category_context': widget.initialCategory ?? 'General',
              'happened_at': DateTime.now().toUtc().toIso8601String(),
            },
          ]);
        } catch (e) {
          debugPrint('Supabase chat save skipped: $e');
        }
      } else {
        throw Exception('API ${apiResponse.statusCode}');
      }
    } catch (e) {
      debugPrint('Chat send error: $e');
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          isBot: true,
          content:
              'I could not reach the reflection server right now. Your thought matters — please try again in a moment.',
          timestamp: DateTime.now(),
        ));
      });
      _scrollToBottom();
    }
  }

  Future<void> _reportMessage(String content) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.cardBorder),
        ),
        title: const Text(
          'Report this question',
          style: TextStyle(
            color: AppColors.textLight,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'If this prompt felt inaccurate, offensive, or inappropriate, let us know so we can review and improve it.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Submit report',
              style: TextStyle(
                color: AppColors.errorColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _supabase.from('content_reports').insert({
        'user_id': _userId.isEmpty ? null : _userId,
        'content': content,
        'source': 'daily_checkin_chat',
        'category': widget.initialCategory ?? 'General',
      });
    } catch (e) {
      debugPrint('Report save error: $e');
    }

    _showSnack('Thank you. Your report has been recorded for review.');
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: animate ? 280 : 1),
        curve: Curves.easeOut,
      );
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: AppColors.textLight)),
        backgroundColor: AppColors.cardBackground,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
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
          bottom: !widget.embedded,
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
                    if (!widget.embedded && Navigator.canPop(context))
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.textLight,
                        ),
                        onPressed: () => Navigator.pop(context),
                      )
                    else
                      const SizedBox(width: 48),
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            'Daily check-in',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textLight,
                            ),
                          ),
                          SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 4,
                                backgroundColor: AppColors.accentGreen,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Private session',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.calendar_today_outlined,
                        color: AppColors.textLight,
                        size: 20,
                      ),
                      tooltip: 'Reflection history',
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.reflectionHistory,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Messages + Verified verse card ─────────────────────────
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                  children: [
                    _buildVerifiedVerseCard(),
                    const SizedBox(height: 20),
                    ..._messages.asMap().entries.map((entry) {
                      final isLast = entry.key == _messages.length - 1;
                      return _buildBubble(entry.value, showReport: isLast);
                    }),
                    if (_isTyping) _buildTypingIndicator(),
                  ],
                ),
              ),

              // ── Input bar ───────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A202C),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: _isListening
                                ? AppColors.accentGreen
                                : AppColors.cardBorder,
                          ),
                        ),
                        child: TextField(
                          controller: _textController,
                          style: const TextStyle(
                            color: AppColors.textLight,
                            fontSize: 14.5,
                          ),
                          textInputAction: TextInputAction.send,
                          onSubmitted: _sendMessage,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: _isListening
                                ? 'Listening...'
                                : 'Reflect honestly or speak...',
                            hintStyle: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _hasText
                          ? () => _sendMessage(_textController.text)
                          : _toggleListening,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _isListening
                              ? AppColors.accentGlow
                              : AppColors.accentGreen,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _hasText
                              ? Icons.arrow_upward_rounded
                              : (_isListening
                                  ? Icons.stop_rounded
                                  : Icons.mic_none_rounded),
                          color: AppColors.textDark,
                          size: 24,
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

  Widget _buildVerifiedVerseCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accentAmber.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accentAmber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.accentAmber.withValues(alpha: 0.35),
              ),
            ),
            child: const Text(
              'Verified verse',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accentAmber,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _verseText,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: AppColors.textLight,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _verseRef,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg, {bool showReport = false}) {
    final isBot = msg.isBot;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment:
            isBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isBot
                  ? AppColors.cardBackground.withValues(alpha: 0.94)
                  : const Color(0xFF1A222E),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isBot
                    ? AppColors.cardBorder
                    : AppColors.accentGreen.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              msg.content,
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.textLight,
              ),
            ),
          ),
          if (showReport) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => _reportMessage(msg.content),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.errorColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 14,
                        color: AppColors.errorColor,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Report this question',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.errorColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Text(
          'Reflecting…',
          style: TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
