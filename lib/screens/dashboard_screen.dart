// lib/screens/dashboard_screen.dart
// Premium redesign — three-engine shell with glassmorphic nav and animated home tab.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/screens/self_eval/reflection_home_screen.dart';
import 'package:self_evaluator/screens/journeys/journeys_screen.dart';
import 'package:self_evaluator/screens/chatbot/chatbot_screen.dart';
import 'package:self_evaluator/screens/self_eval/reflection_history_screen.dart';
import 'package:self_evaluator/screens/profile/settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  String? _lastReflectionDate;
  bool _religiousReminders = false;
  String _greeting = 'Assalamu Alaikum';

  late AnimationController _heroAnim;
  late AnimationController _navAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    _heroAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _navAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _fadeAnim = CurvedAnimation(
      parent: _heroAnim,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutCubic));

    _heroAnim.forward();
    _navAnim.forward();

    _setGreeting();
    _loadUserData();
  }

  void _setGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) {
      _greeting = 'Good morning ☀️';
    } else if (h < 17) {
      _greeting = 'Good afternoon 🌤️';
    } else {
      _greeting = 'Good evening 🌙';
    }
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        final lastDate = data['lastReflectionDate'] as Timestamp?;
        setState(() {
          _lastReflectionDate = lastDate != null
              ? DateFormat('MMM d, yyyy').format(lastDate.toDate())
              : null;
          _religiousReminders = data['religiousRemindersEnabled'] ?? false;
        });
      }
    } catch (_) {}
  }

  String _getUserFirstName() {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      return user.displayName!.split(' ').first;
    }
    return 'Friend';
  }

  @override
  void dispose() {
    _heroAnim.dispose();
    _navAnim.dispose();
    super.dispose();
  }

  // ─── HOME TAB ─────────────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Top header
        SliverToBoxAdapter(
          child: SlideTransition(
            position: _slideAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: _buildHeader(),
            ),
          ),
        ),

        // ── Quick action strip
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildQuickActions(),
          ),
        ),

        // ── Daily check-in card (Engine 1)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildDailyCheckinCard(),
          ),
        ),

        // ── Life Categories teaser (Engine 2)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildEngineTeaser(
              title: 'Life Category Journey',
              subtitle: 'Deep-dive into what shapes you',
              icon: Icons.explore_rounded,
              accentColor: const Color(0xFF7C6DFA),
              onTap: () => setState(() => _selectedIndex = 1),
            ),
          ),
        ),

        // ── Muhasabah Pool teaser (Engine 3)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildEngineTeaser(
              title: 'Muhasabah Pool',
              subtitle: 'Anonymous peer reflection — coming soon',
              icon: Icons.group_rounded,
              accentColor: const Color(0xFF38D9C0),
              onTap: null,
              isLocked: true,
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.accentGreen,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getUserFirstName(),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textLight,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _selectedIndex = 4),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.cardBackground,
                    border: Border.all(
                      color: AppColors.accentGreen.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.textLight,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
          if (_lastReflectionDate != null) ...[
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.accentGreen.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded,
                      size: 13, color: AppColors.accentGreen),
                  const SizedBox(width: 6),
                  Text(
                    'Last reflection: $_lastReflectionDate',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.accentGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {
        'icon': Icons.chat_bubble_outline_rounded,
        'label': 'Chat',
        'color': const Color(0xFF7C6DFA),
        'onTap': () => setState(() => _selectedIndex = 3),
      },
      {
        'icon': Icons.explore_rounded,
        'label': 'Journey',
        'color': const Color(0xFF38D9C0),
        'onTap': () => setState(() => _selectedIndex = 1),
      },
      {
        'icon': Icons.history_rounded,
        'label': 'History',
        'color': const Color(0xFFFFB347),
        'onTap': () => setState(() => _selectedIndex = 2),
      },
      {
        'icon': Icons.settings_rounded,
        'label': 'Settings',
        'color': AppColors.textLight.withValues(alpha: 0.7),
        'onTap': () => setState(() => _selectedIndex = 4),
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: actions.map((a) {
          final color = a['color'] as Color;
          return Expanded(
            child: GestureDetector(
              onTap: a['onTap'] as VoidCallback?,
              child: Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: color.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(a['icon'] as IconData, color: color, size: 22),
                    const SizedBox(height: 6),
                    Text(
                      a['label'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDailyCheckinCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(context, AppRoutes.reflectionHome),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.accentGreen.withValues(alpha: 0.85),
                const Color(0xFF00CC66),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentGreen.withValues(alpha: 0.35),
                blurRadius: 28,
                spreadRadius: 2,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ENGINE 1',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Today's Check-In",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "How are you feeling today? Chat with Abdullah.",
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.primaryDark.withValues(alpha: 0.7),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Start reflection →',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primaryDark.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.self_improvement_rounded,
                  color: AppColors.primaryDark,
                  size: 32,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEngineTeaser({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback? onTap,
    bool isLocked = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: accentColor.withValues(alpha: isLocked ? 0.15 : 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: isLocked ? 0.04 : 0.1),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isLocked ? 0.08 : 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isLocked ? Icons.lock_rounded : icon,
                  color:
                      accentColor.withValues(alpha: isLocked ? 0.5 : 1.0),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isLocked
                            ? AppColors.textLight.withValues(alpha: 0.4)
                            : AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textLight.withValues(
                            alpha: isLocked ? 0.3 : 0.65),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLocked)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: accentColor.withValues(alpha: 0.6),
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── NAV SHELL ────────────────────────────────────────────────────────────

  List<Widget> get _pages => [
        _buildHomeTab(), // 0 — Home
        const JourneysScreen(), // 1 — Journeys (Engine 2)
        const ReflectionHistoryScreen(), // 2 — History
        const ChatbotScreen(), // 3 — Chat (Engine 1 full)
        const SettingsScreen(), // 4 — Settings
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: _buildNavBar(),
    );
  }

  Widget _buildNavBar() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Home'},
      {'icon': Icons.explore_rounded, 'label': 'Journeys'},
      {'icon': Icons.history_rounded, 'label': 'History'},
      {'icon': Icons.chat_bubble_outline_rounded, 'label': 'Chat'},
      {'icon': Icons.person_rounded, 'label': 'You'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground.withValues(alpha: 0.92),
        border: Border(
          top: BorderSide(
            color: AppColors.accentGreen.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final isActive = _selectedIndex == i;
              final color = isActive
                  ? AppColors.accentGreen
                  : AppColors.textLight.withValues(alpha: 0.45);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _selectedIndex = i),
                child: SizedBox(
                  width: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: isActive ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          items[i]['icon'] as IconData,
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          color: color,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}