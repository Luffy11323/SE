// lib/screens/dashboard_screen.dart
// Redesigned Home dashboard & 5-tab shell matching the Self Evaluator UI mockups:
// Home, Journeys, History, Chat, You — with Islamic geometric top/bottom pattern,
// gentle streak pill, Daily check-in hero card with emerald glow, and clean cards.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/screens/journeys/journeys_screen.dart';
import 'package:self_evaluator/screens/chatbot/chatbot_screen.dart';
import 'package:self_evaluator/screens/self_eval/reflection_history_screen.dart';
import 'package:self_evaluator/screens/profile/settings_screen.dart';
import 'package:self_evaluator/widgets/brand_logo.dart';
import 'package:self_evaluator/widgets/islamic_pattern_bg.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  String _greeting = 'Good evening';
  int _streakDays = 5;
  DateTime? _lastBackPressTime;

  final Set<int> _activatedTabs = {0};

  late AnimationController _heroAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _heroAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutCubic);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutCubic));
    _heroAnim.forward();

    _setGreeting();
    _loadUserData();
  }

  void _setGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) {
      _greeting = 'Good morning';
    } else if (h < 17) {
      _greeting = 'Good afternoon';
    } else {
      _greeting = 'Good evening';
    }
  }

  Future<void> _loadUserData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select('streak_days')
          .eq('id', user.id)
          .maybeSingle();
      if (row != null && mounted) {
        setState(() {
          _streakDays = (row['streak_days'] as int?) ?? 5;
        });
      }
    } catch (_) {}
  }

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;
    Haptic.selection();
    setState(() {
      _selectedIndex = index;
      _activatedTabs.add(index);
    });
  }

  void _handleBackPress() {
    if (_selectedIndex != 0) {
      _onTabSelected(0);
      return;
    }
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Press back again to exit',
            style: TextStyle(color: AppColors.textLight),
          ),
          backgroundColor: AppColors.cardBackground,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: AppColors.cardBorder),
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _heroAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Stack(
          children: [
            _buildLazyTab(0, _buildHomeTab()),
            _buildLazyTab(1, const JourneysScreen()),
            _buildLazyTab(2, const ReflectionHistoryScreen()),
            _buildLazyTab(3, const ChatbotScreen()),
            _buildLazyTab(4, const SettingsScreen(embedded: true)),
          ],
        ),
        bottomNavigationBar: _buildBottomNavBar(),
      ),
    );
  }

  Widget _buildLazyTab(int index, Widget child) {
    final isActivated = _activatedTabs.contains(index);
    final isSelected = _selectedIndex == index;
    return Offstage(
      offstage: !isSelected,
      child: TickerMode(
        enabled: isSelected,
        child: isActivated ? child : const SizedBox.shrink(),
      ),
    );
  }

  // ─── HOME TAB ──────────────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    return IslamicPatternBackground(
      topHeight: 160,
      bottomHeight: 140,
      opacity: 0.08,
      child: SafeArea(
        bottom: false,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              children: [
                // Top row: brand label + gentle streak badge
                Row(
                  children: [
                    const Text(
                      'Self Evaluator',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFFB5BDC9),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentAmber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.accentAmber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: AppColors.accentAmber,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$_streakDays day gentle streak',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentAmber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Greeting
                Text(
                  _greeting,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textLight,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Take a quiet moment for yourself',
                  style: TextStyle(
                    fontSize: 14.5,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 24),

                // Daily Check-in Hero Card with subtle emerald top-right glow
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.accentGreen.withValues(alpha: 0.22),
                    ),
                    gradient: RadialGradient(
                      center: const Alignment(0.75, -0.85),
                      radius: 1.35,
                      colors: [
                        AppColors.accentGreen.withValues(alpha: 0.22),
                        AppColors.cardBackground,
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daily check-in',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const BrandLogo(size: 74, monochrome: true),
                        const SizedBox(height: 18),
                        const Text(
                          'How was your day? Take a quiet moment to pause and reflect.',
                          style: TextStyle(
                            fontSize: 14.5,
                            height: 1.45,
                            color: Color(0xFFB8C0CC),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              Haptic.selection();
                              _onTabSelected(3);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentGreen,
                              foregroundColor: AppColors.textDark,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(26),
                              ),
                            ),
                            child: const Text(
                              'Begin reflection',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Navigation Cards
                _buildNavCard(
                  title: 'Journeys',
                  icon: Icons.route_rounded,
                  accent: AppColors.accentViolet,
                  onTap: () => _onTabSelected(1),
                ),
                const SizedBox(height: 12),
                _buildNavCard(
                  title: 'History',
                  icon: Icons.calendar_today_outlined,
                  accent: const Color(0xFF9AA3B2),
                  onTap: () => _onTabSelected(2),
                ),
                const SizedBox(height: 12),
                _buildNavCard(
                  title: 'Feedback Pool',
                  icon: Icons.forum_outlined,
                  accent: AppColors.accentTeal,
                  onTap: () {
                    Haptic.selection();
                    Navigator.pushNamed(context, AppRoutes.poolsHome);
                  },
                ),
                const SizedBox(height: 12),
                _buildNavCard(
                  title: 'Group Cycle',
                  icon: Icons.groups_outlined,
                  accent: AppColors.accentGreen,
                  onTap: () {
                    Haptic.selection();
                    Navigator.pushNamed(context, AppRoutes.groupCycle);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavCard({
    required String title,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.cardBackground.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textLight,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedText.withValues(alpha: 0.55),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── 5-TAB BOTTOM NAVIGATION BAR ───────────────────────────────────────────
  Widget _buildBottomNavBar() {
    final items = [
      (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home', color: AppColors.accentGreen),
      (icon: Icons.route_outlined, activeIcon: Icons.route_rounded, label: 'Journeys', color: AppColors.accentViolet),
      (icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: 'History', color: AppColors.accentTeal),
      (icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'Chat', color: AppColors.accentGreen),
      (icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'You', color: AppColors.accentGreen),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.navBackground,
        border: Border(top: BorderSide(color: AppColors.faintBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = _selectedIndex == i;
              final color = selected ? item.color : const Color(0xFF9AA3B2);
              return Expanded(
                child: InkWell(
                  onTap: () => _onTabSelected(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        color: color,
                        size: 23,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          color: color,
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
