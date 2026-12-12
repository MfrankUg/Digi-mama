class CommunityReply {
  const CommunityReply({
    required this.id,
    required this.authorName,
    required this.text,
    required this.timeAgo,
    this.avatarAsset,
  });

  final String id;
  final String authorName;
  final String text;
  final String timeAgo;
  final String? avatarAsset;
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.authorName,
    required this.stageLabel,
    required this.topic,
    required this.content,
    required this.timeAgo,
    this.avatarAsset,
    this.likesCount = 0,
    this.isLiked = false,
    this.isAnonymous = false,
    this.replies = const [],
  });

  final String id;
  final String authorName;
  final String stageLabel;
  final String topic;
  final String content;
  final String timeAgo;
  final String? avatarAsset;
  final int likesCount;
  final bool isLiked;
  final bool isAnonymous;
  final List<CommunityReply> replies;

  CommunityPost copyWith({
    int? likesCount,
    bool? isLiked,
    List<CommunityReply>? replies,
  }) {
    return CommunityPost(
      id: id,
      authorName: authorName,
      stageLabel: stageLabel,
      topic: topic,
      content: content,
      timeAgo: timeAgo,
      avatarAsset: avatarAsset,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      isAnonymous: isAnonymous,
      replies: replies ?? this.replies,
    );
  }
}

class SavingsEntry {
  const SavingsEntry({
    required this.id,
    required this.amountUgx,
    required this.note,
    required this.channel,
    required this.recordedAt,
  });

  final String id;
  final int amountUgx;
  final String note;
  final String channel; // Mobile Money, Cash Box, SACCO
  final DateTime recordedAt;
}

class InsurancePlanOption {
  const InsurancePlanOption({
    required this.id,
    required this.name,
    required this.monthlyUgx,
    required this.summary,
    required this.highlights,
    required this.accentHex,
  });

  final String id;
  final String name;
  final String monthlyUgx;
  final String summary;
  final List<String> highlights;
  final int accentHex;
}

class PolicyApplication {
  const PolicyApplication({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.district,
    required this.planName,
    required this.submittedAt,
  });

  final String id;
  final String fullName;
  final String phone;
  final String district;
  final String planName;
  final DateTime submittedAt;
}
