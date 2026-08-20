// lib/models/category_journey_model.dart

class CategoryJourney {
  final String category;

  /// 'no_session' | 'ongoing' | 'completed'
  final String status;

  final int pendingCount;
  final DateTime? lastActive;
  final String? sessionId;
  final String? summary;
  final String? progressNote;
  final double? overallAvg;
  final List<String> mainLoopholes;

  const CategoryJourney({
    required this.category,
    required this.status,
    this.pendingCount = 0,
    this.lastActive,
    this.sessionId,
    this.summary,
    this.progressNote,
    this.overallAvg,
    this.mainLoopholes = const [],
  });

  bool get hasSession => status != 'no_session';
  bool get isCompleted => status == 'completed';
  bool get isOngoing => status == 'ongoing';

  /// Build from the backend's GET /journey/{user_id} response
  factory CategoryJourney.fromBackend(
      String category, Map<String, dynamic> data) {
    final pending = data['pending_questions'] as int? ?? 0;
    String status = 'no_session';
    if (pending > 0) {
      status = 'ongoing';
    } else if ((data['cumulative_summary'] as Map?)?.isNotEmpty == true) {
      status = 'completed';
    }

    final cumSummary = data['cumulative_summary'] as Map<String, dynamic>?;

    return CategoryJourney(
      category: category,
      status: status,
      pendingCount: pending,
      sessionId: data['id']?.toString(),
      summary: cumSummary?['progress_note']?.toString(),
      progressNote: cumSummary?['progress_note']?.toString(),
      overallAvg: (cumSummary?['overall_avg'] as num?)?.toDouble(),
      mainLoopholes: List<String>.from(data['main_loopholes'] ?? []),
    );
  }

  /// Build from a direct Supabase chat_history query (legacy fallback)
  factory CategoryJourney.fromSupabase(
      String category, Map<String, dynamic> row) {
    final pending = (row['pending_count'] as int?) ?? 0;
    final happenedAt = row['happened_at'] != null
        ? DateTime.tryParse(row['happened_at'].toString())
        : null;

    String status = 'no_session';
    if (pending > 0) status = 'ongoing';

    return CategoryJourney(
      category: category,
      status: status,
      pendingCount: pending,
      lastActive: happenedAt,
      sessionId: row['id']?.toString(),
    );
  }

  CategoryJourney copyWith({
    String? category,
    String? status,
    int? pendingCount,
    DateTime? lastActive,
    String? sessionId,
    String? summary,
    String? progressNote,
    double? overallAvg,
    List<String>? mainLoopholes,
  }) {
    return CategoryJourney(
      category: category ?? this.category,
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastActive: lastActive ?? this.lastActive,
      sessionId: sessionId ?? this.sessionId,
      summary: summary ?? this.summary,
      progressNote: progressNote ?? this.progressNote,
      overallAvg: overallAvg ?? this.overallAvg,
      mainLoopholes: mainLoopholes ?? this.mainLoopholes,
    );
  }
}
