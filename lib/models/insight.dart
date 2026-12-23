import '../utils/status.dart';

class Insight {
  final String title;
  final String detail;
  final Level level;
  final String? recommendation;
  final String? category;
  final DateTime? timestamp;

  const Insight(
      this.title,
      this.detail,
      this.level, {
        this.recommendation,
        this.category,
        this.timestamp,
      });

  bool get isGood => level == Level.good;

  bool get isWarning => level == Level.warn;

  bool get isCritical => level == Level.bad;

  bool get hasRecommendation =>
      recommendation?.trim().isNotEmpty ?? false;

  String get severityLabel {
    switch (level) {
      case Level.good:
        return 'Normal';
      case Level.warn:
        return 'Attention';
      case Level.bad:
        return 'High Priority';
    }
  }

  int get priority {
    switch (level) {
      case Level.good:
        return 0;
      case Level.warn:
        return 1;
      case Level.bad:
        return 2;
    }
  }

  Insight copyWith({
    String? title,
    String? detail,
    Level? level,
    String? recommendation,
    String? category,
    DateTime? timestamp,
  }) {
    return Insight(
      title ?? this.title,
      detail ?? this.detail,
      level ?? this.level,
      recommendation: recommendation ?? this.recommendation,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  factory Insight.fromJson(Map<String, dynamic> json) {
    return Insight(
      json['title'] as String,
      json['detail'] as String,
      Level.values.byName(json['level'] as String),
      recommendation: json['recommendation'] as String?,
      category: json['category'] as String?,
      timestamp: DateTime.tryParse(
        json['timestamp']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'detail': detail,
      'level': level.name,
      'recommendation': recommendation,
      'category': category,
      'timestamp': timestamp?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'Insight(title: $title, level: ${level.name})';
  }
}