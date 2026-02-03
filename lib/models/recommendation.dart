enum RecommendationType {
  performance,
  size,
  bestPractice,
  security,
  architecture,
}

enum RecommendationSeverity {
  low,
  medium,
  high,
  critical,
}

class Recommendation {
  final String id;
  final String title;
  final String description;
  final RecommendationType type;
  final RecommendationSeverity severity;
  final String? codeExample;
  final String? fixSuggestion;
  final Map<String, dynamic>? metadata;

  Recommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.severity,
    this.codeExample,
    this.fixSuggestion,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'type': type.name,
        'severity': severity.name,
        'codeExample': codeExample,
        'fixSuggestion': fixSuggestion,
        'metadata': metadata,
      };

  factory Recommendation.fromJson(Map<String, dynamic> json) => Recommendation(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        type: RecommendationType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => RecommendationType.bestPractice,
        ),
        severity: RecommendationSeverity.values.firstWhere(
          (e) => e.name == json['severity'],
          orElse: () => RecommendationSeverity.medium,
        ),
        codeExample: json['codeExample'] as String?,
        fixSuggestion: json['fixSuggestion'] as String?,
        metadata: json['metadata'] as Map<String, dynamic>?,
      );
}

