class ModerationResult {
  final bool allowed;
  final String reason;
  final String category;

  const ModerationResult({
    required this.allowed,
    required this.reason,
    this.category = 'general',
  });

  factory ModerationResult.fromJson(Map<String, dynamic> json) {
    return ModerationResult(
      allowed: json['allowed'] == true,
      reason: (json['reason'] as String? ?? '').trim(),
      category: (json['category'] as String? ?? 'general').trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'allowed': allowed,
      'reason': reason,
      'category': category,
    };
  }
}