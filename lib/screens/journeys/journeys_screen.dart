// lib/screens/journeys/journeys_screen.dart
// Rebuilt to read from `journeys` table (matches backend schema).
// Displays active journeys + available categories. Tapping routes to MCQSessionScreen.

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:self_evaluator/constants/colors.dart';
import 'package:self_evaluator/constants/app_routes.dart';
import 'package:self_evaluator/models/category_journey_model.dart';
import 'package:self_evaluator/utils/user_identity.dart';

class JourneysScreen extends StatefulWidget {
  const JourneysScreen({super.key});

  @override
  State<JourneysScreen> createState() => _JourneysScreenState();
}

class _JourneysScreenState extends State<JourneysScreen>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;
  late final String _userId = AppIdentity.uid();

  Map<String, CategoryJourney> _journeyMap = {};
  bool _isLoading = true;
  late RealtimeChannel _channel;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // Canonical category list — aligned with mcqs.json categories in backend
  static const List<Map<String, dynamic>> _allCategories = [
    {'name': 'Religious Self',        'icon': Icons.mosque_rounded,              'color': Color(0xFF00FF80)},
    {'name': 'Emotional Self',        'icon': Icons.sentiment_satisfied_rounded, 'color': Color(0xFFFFB347)},
    {'name': 'Professional Life',     'icon': Icons.work_outline_rounded,        'color': Color(0xFF7C6DFA)},
    {'name': 'Social Life',           'icon': Icons.group_rounded,               'color': Color(0xFF4FC3F7)},
    {'name': 'Family Role',           'icon': Icons.family_restroom_rounded,     'color': Color(0xFFFF8A80)},
    {'name': 'Relationships',         'icon': Icons.favorite_rounded,            'color': Color(0xFFFF6090)},
    {'name': 'Intelligence (IQ)',     'icon': Icons.psychology_rounded,          'color': Color(0xFF38D9C0)},
    {'name': 'Online Persona',        'icon': Icons.language_rounded,            'color': Color(0xFF80DEEA)},
    {'name': 'Identity / Core Values','icon': Icons.self_improvement_rounded,    'color': Color(0xFFCE93D8)},
    {'name': 'Sports / Fitness',      'icon': Icons.fitness_center_rounded,      'color': Color(0xFFEF9A9A)},
    {'name': 'Academic Life',         'icon': Icons.school_rounded,              'color': Color(0xFFA5D6A7)},
    {'name': 'General',              'icon': Icons.chat_bubble_outline_rounded, 'color': Color(0xFF607D8B)},
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOutCubic);
    _loadJourneys();
    _setupRealtime();
  }

  Future<void> _loadJourneys() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final response = await supabase
          .from('journeys')
          .select()
          .eq('user_id', _userId)
          .order('last_active_at', ascending: false);

      final map = <String, CategoryJourney>{};
      for (final row in response) {
        final cat = row['category'] as String? ?? 'General';
        map[cat] = CategoryJourney.fromBackend(cat, {
          'id': row['id'],
          'pending_questions':
              (row['pending_questions'] as List?)?.length ?? 0,
          'cumulative_summary': row['cumulative_summary'],
          'main_loopholes': row['main_loopholes'] ?? [],
          'overall_avg': row['overall_avg_score'],
        });
      }

      if (mounted) {
        setState(() {
          _journeyMap = map;
          _isLoading = false;
        });
        _fadeCtrl.forward(from: 0);
      }
    } catch (e) {
      debugPrint('Error loading journeys: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _fadeCtrl.forward(from: 0);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database connection failed. Please ensure the Supabase schema is deployed. ($e)'),
            backgroundColor: AppColors.errorColor,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    }
  }

  void _setupRealtime() {
    _channel = supabase.channel('journeys_tab').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'journeys',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: _userId,
      ),
      callback: (payload) {
        if (!mounted) return;
        _loadJourneys();
      },
    ).subscribe();
  }

  void _openCategory(String category) {
    Navigator.pushNamed(
      context,
      AppRoutes.mcqSession,
      arguments: {
        'category': category,
        'isNewSession': !_journeyMap.containsKey(category),
      },
    );
  }

  @override
  void dispose() {
    _channel.unsubscribe();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Separate active vs not-started
    final activeCategories = _allCategories
        .where((c) => _journeyMap.containsKey(c['name']))
        .toList();
    final freshCategories = _allCategories
        .where((c) => !_journeyMap.containsKey(c['name']))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accentGreen))
            : RefreshIndicator(
                onRefresh: _loadJourneys,
                color: AppColors.accentGreen,
                backgroundColor: AppColors.cardBackground,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // ── Header
                    SliverToBoxAdapter(child: _buildHeader()),

                    // ── Active journeys
                    if (activeCategories.isNotEmpty) ...[
                      _sectionLabel('Active Journeys 🔥'),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (_, i) {
                              final cat = activeCategories[i];
                              final journey = _journeyMap[cat['name']]!;
                              return FadeTransition(
                                opacity: _fadeAnim,
                                child: _buildActiveCard(cat, journey),
                              );
                            },
                            childCount: activeCategories.length,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 8)),
                    ],

                    // ── Fresh starts
                    _sectionLabel(activeCategories.isEmpty
                        ? 'Start Your First Journey'
                        : 'Explore More'),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.25,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => FadeTransition(
                            opacity: _fadeAnim,
                            child: _buildFreshCard(freshCategories[i]),
                          ),
                          childCount: freshCategories.length,
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Life Journeys',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textLight,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Engine 2 · Deep-dive category reflections',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textLight.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textLight.withValues(alpha: 0.7),
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCard(Map<String, dynamic> cat, CategoryJourney journey) {
    final color = cat['color'] as Color;
    final hasPending = journey.pendingCount > 0;

    return GestureDetector(
      onTap: () => _openCategory(cat['name'] as String),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.cardBackground.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.12),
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
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(cat['icon'] as IconData, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat['name'] as String,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (journey.progressNote != null)
                    Text(
                      journey.progressNote!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textLight.withValues(alpha: 0.6),
                      ),
                    ),
                  if (journey.overallAvg != null)
                    Row(
                      children: [
                        Icon(Icons.bar_chart_rounded, size: 13, color: color),
                        const SizedBox(width: 4),
                        Text(
                          'Avg ${journey.overallAvg!.toStringAsFixed(1)}/5',
                          style: TextStyle(
                            fontSize: 12,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Column(
              children: [
                if (hasPending)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '${journey.pendingCount} left',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Icon(Icons.check_circle_rounded,
                      color: AppColors.accentGreen, size: 20),
                const SizedBox(height: 4),
                Icon(Icons.arrow_forward_ios_rounded,
                    color: color.withValues(alpha: 0.5), size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFreshCard(Map<String, dynamic> cat) {
    final color = cat['color'] as Color;

    return GestureDetector(
      onTap: () => _openCategory(cat['name'] as String),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: color.withValues(alpha: 0.2),
              width: 1,
              style: BorderStyle.solid),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(cat['icon'] as IconData,
                color: color.withValues(alpha: 0.7), size: 30),
            const SizedBox(height: 10),
            Text(
              cat['name'] as String,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textLight.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              'Tap to start',
              style: TextStyle(
                fontSize: 11,
                color: color.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}