class ProgressReport {
  const ProgressReport({
    required this.writing,
    required this.chart,
    required this.recentWritings,
    required this.vocabulary,
    required this.topicMasteries,
  });

  final Map<String, dynamic> writing;
  final List<Map<String, dynamic>> chart;
  final List<Map<String, dynamic>> recentWritings;
  final Map<String, dynamic> vocabulary;
  final List<Map<String, dynamic>> topicMasteries;

  factory ProgressReport.fromJson(Map<String, dynamic> json) => ProgressReport(
    writing: Map<String, dynamic>.from(json['writing'] as Map),
    chart: (json['writing_chart_last_7_days'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(),
    recentWritings: (json['recent_writings'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(),
    vocabulary: Map<String, dynamic>.from(json['vocabulary'] as Map),
    topicMasteries: (json['topic_masteries'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(),
  );
}
