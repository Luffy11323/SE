// lib/screens/dashboard_screen.dart
// Overhauled dashboard: Refined dark aesthetics, Gamification (Streak, XP, Level),
// Hamburger Drawer, Back-button double-tap handling, and Optimized Lazy Rendering.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/screens/journeys/journeys_screen.dart';
import 'package:self_evaluator/screens/chatbot/chatbot_screen.dart';
import 'package:self_evaluator/screens/self_eval/reflection_history_screen.dart';
import 'package:self_evaluator/widgets/gamification/xp_ring.dart';
import 'package:self_evaluator/widgets/gamification/streak_badge.dart';
import 'package:self_evaluator/utils/haptic_feedback.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedIndex = 0;
  String? _lastReflectionDate;
  String _greeting = 'Assalamu Alaikum';

  // Gamification state
  int _streakDays = 3;
  int _userLevel = 2;
  int _currentXp = 340;
  int _targetXp = 500;

  // Back button exit prevention
  DateTime? _lastBackPressTime;

  // Lazy tab initialization tracker
  final Set<int> _activatedTabs = {0};

  late AnimationController _heroAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    _heroAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnim = CurvedAnimation(
      parent: _heroAnim,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutCubic));

    _heroAnim.forward();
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
          _streakDays = (data['streakDays'] as int?) ?? 3;
          _userLevel = (data['level'] as int?) ?? 2;
          _currentXp = (data['currentXp'] as int?) ?? 340;
          _targetXp = (data['targetXp'] as int?) ?? 500;
        });
      }
    } catch (_) {}
  }

  String _getUserFirstName() {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      return user.displayName!.split(' ').first;
    }
    return 'Seeker';
  }

  String _getUserEmail() {
    final user = FirebaseAuth.instance.currentUser;
    return user?.email ?? 'anonymous@selfevaluator.app';
  }

  void _onTabSelected(int index) {
    if (_selectedIndex == index) return;
    Haptic.selection();
    setState(() {
      _selectedIndex = index;
      _activatedTabs.add(index);
    });
  }

  @override
  void dispose() {
    _heroAnim.dispose();
    super.dispose();
  }

  // ─── BACK BUTTON LOGIC ───────────────────────────────────────────────────
  void _handleBackPress() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
      return;
    }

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
          content: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.accentGreen, size: 18),
              SizedBox(width: 10),
              Text('Press back again to exit'),
            ],
          ),
          backgroundColor: AppColors.cardBackground,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: AppColors.accentGreen.withValues(alpha: 0.2)),
          ),
        ),
      );
    } else {
      // Second press in 2s: allow app close
      Navigator.of(context).pop();
    }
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
        key: _scaffoldKey,
        backgroundColor: AppColors.primaryDark,
        drawer: _buildDrawer(),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopAppBar(),
              Expanded(child: _buildBodyTabs()),
            ],
          ),
        ),
        bottomNavigationBar: _buildNavBar(),
      ),
    );
  }

  // ─── TOP APP BAR ─────────────────────────────────────────────────────────
  Widget _buildTopAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        border: Border(
          bottom: BorderSide(
            color: AppColors.faintBorder,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Hamburger Icon
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.faintBorder),
              ),
              child: const Icon(
                Icons.menu_rounded,
                color: AppColors.textLight,
                size: 20,
              ),
            ),
            onPressed: () {
              Haptic.selection();
              _scaffoldKey.currentState?.openDrawer();
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _greeting,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.accentGreen,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                Text(
                  _getUserFirstName(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textLight,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          // Streak Counter
          StreakBadge(
            streakDays: _streakDays,
            compact: true,
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 8),
          // Mini XP Ring Avatar
          GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: XpRing(
              progress: _currentXp / _targetXp,
              currentXp: _currentXp,
              targetXp: _targetXp,
              level: _userLevel,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }

  // ─── LAZY TAB STACK ──────────────────────────────────────────────────────
  Widget _buildBodyTabs() {
    return Stack(
      children: [
        _buildLazyTab(0, _buildHomeTab()),
        _buildLazyTab(1, const JourneysScreen()),
        _buildLazyTab(2, const ChatbotScreen()),
        _buildLazyTab(3, const ReflectionHistoryScreen()),
      ],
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

  // ─── SIDE DRAWER ─────────────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppColors.cardBackground,
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header with Gamification Profile
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.elevated,
                border: Border(
                  bottom: BorderSide(color: AppColors.faintBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      XpRing(
                        progress: _currentXp / _targetXp,
                        currentXp: _currentXp,
                        targetXp: _targetXp,
                        level: _userLevel,
                        size: 56,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getUserFirstName(),
                              style: const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              _getUserEmail(),
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // XP Progress Line
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Level $_userLevel Muhasabah',
                        style: const TextStyle(
                          color: AppColors.accentViolet,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$_currentXp / $_targetXp XP',
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _currentXp / _targetXp,
                      minHeight: 6,
                      backgroundColor: AppColors.primaryDark,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accentViolet,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                children: [
                  _buildDrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Home Dashboard',
                    onTap: () {
                      Navigator.pop(context);
                      _onTabSelected(0);
                    },
                    isSelected: _selectedIndex == 0,
                  ),
                  _buildDrawerItem(
                    icon: Icons.explore_rounded,
                    label: 'Life Journeys (Engine 2)',
                    onTap: () {
                      Navigator.pop(context);
                      _onTabSelected(1);
                    },
                    isSelected: _selectedIndex == 1,
                  ),
                  _buildDrawerItem(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Abdullah AI (Engine 1)',
                    onTap: () {
                      Navigator.pop(context);
                      _onTabSelected(2);
                    },
                    isSelected: _selectedIndex == 2,
                  ),
                  _buildDrawerItem(
                    icon: Icons.group_rounded,
                    label: 'Muhasabah Pools (Engine 3)',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.poolsHome);
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.history_rounded,
                    label: 'Reflection History',
                    onTap: () {
                      Navigator.pop(context);
                      _onTabSelected(3);
                    },
                    isSelected: _selectedIndex == 3,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Divider(color: Colors.white12),
                  ),
                  _buildDrawerItem(
                    icon: Icons.settings_rounded,
                    label: 'Settings & Profile',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.settings);
                    },
                  ),
                ],
              ),
            ),

            // Footer / Logout
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  Haptic.selection();
                  await FirebaseAuth.instance.signOut();
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.welcome,
                      (route) => false,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.errorColor,
                  side: BorderSide(color: AppColors.errorColor.withValues(alpha: 0.3)),
                  minimumSize: const Size(double.infinity, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    final color = isSelected ? AppColors.accentGreen : AppColors.textLight;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.accentGreen.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: color, size: 22),
        title: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── HOME TAB CONTENT ────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Gamification / Daily quest banner
        SliverToBoxAdapter(
          child: SlideTransition(
            position: _slideAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: _buildGamificationHeader(),
            ),
          ),
        ),

        // Quick action row
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildQuickActions(),
          ),
        ),

        // Daily Check-In Card (Engine 1)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildDailyCheckinCard(),
          ),
        ),

        // Life Categories Deep-Dive (Engine 2)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildEngineTeaser(
              title: 'Life Category Journeys',
              subtitle: 'Adaptive MCQ assessments with personalized insights',
              icon: Icons.explore_rounded,
              accentColor: AppColors.accentViolet,
              tag: 'ENGINE 2',
              onTap: () => _onTabSelected(1),
            ),
          ),
        ),

        // Muhasabah Pool (Engine 3)
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: _buildEngineTeaser(
              title: 'Muhasabah Pools',
              subtitle: 'Collect anonymous 360° growth feedback safely',
              icon: Icons.group_rounded,
              accentColor: AppColors.accentTeal,
              tag: 'ENGINE 3',
              onTap: () => Navigator.pushNamed(context, AppRoutes.poolsHome),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildGamificationHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.faintBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Streak Card
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.streakColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.streakColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_streakDays Days',
                          style: const TextStyle(
                            color: AppColors.textLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _lastReflectionDate != null
                              ? 'Last: $_lastReflectionDate'
                              : 'Current Streak',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 36,
              width: 1,
              color: AppColors.faintBorder,
            ),
            const SizedBox(width: 14),
            // Level & XP
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentViolet.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.stars_rounded,
                      color: AppColors.accentViolet,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level $_userLevel',
                          style: const TextStyle(
                            color: AppColors.textLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_currentXp XP',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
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
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {
        'icon': Icons.chat_bubble_outline_rounded,
        'label': 'Chat AI',
        'color': AppColors.accentGreen,
        'onTap': () => _onTabSelected(2),
      },
      {
        'icon': Icons.explore_rounded,
        'label': 'Journeys',
        'color': AppColors.accentViolet,
        'onTap': () => _onTabSelected(1),
      },
      {
        'icon': Icons.group_rounded,
        'label': 'Pools',
        'color': AppColors.accentTeal,
        'onTap': () => Navigator.pushNamed(context, AppRoutes.poolsHome),
      },
      {
        'icon': Icons.history_rounded,
        'label': 'History',
        'color': AppColors.accentAmber,
        'onTap': () => _onTabSelected(3),
      },
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: actions.map((a) {
          final color = a['color'] as Color;
          return Expanded(
            child: GestureDetector(
              onTap: a['onTap'] as VoidCallback?,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.chatbot,
          arguments: {'category': 'General'},
        ),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF00B27A),
                Color(0xFF007A54),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentGreen.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'ENGINE 1 · DAILY CHECK-IN',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Today's Muhasabah",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Reflect on your mood, actions & intentions with Abdullah AI.",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.85),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        'Start Reflection →',
                        style: TextStyle(
                          color: Color(0xFF007A54),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  color: Colors.white,
                  size: 30,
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
    required String tag,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tag,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: accentColor.withValues(alpha: 0.6),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BOTTOM NAV BAR (4 Core Tabs) ────────────────────────────────────────
  Widget _buildNavBar() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Home'},
      {'icon': Icons.explore_rounded, 'label': 'Journeys'},
      {'icon': Icons.chat_bubble_outline_rounded, 'label': 'Chat'},
      {'icon': Icons.history_rounded, 'label': 'History'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        border: Border(
          top: BorderSide(
            color: AppColors.faintBorder,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final isActive = _selectedIndex == i;
              final color = isActive
                  ? AppColors.accentGreen
                  : AppColors.mutedText;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onTabSelected(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: isActive ? 16 : 0,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.accentGreen.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          items[i]['icon'] as IconData,
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i]['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          color: color,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w500,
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