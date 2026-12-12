import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/app_providers.dart';
import 'connect_models.dart';

class CommunityForumNotifier extends StateNotifier<List<CommunityPost>> {
  CommunityForumNotifier() : super(_initialPosts);

  static final List<CommunityPost> _initialPosts = [
    const CommunityPost(
      id: 'post-1',
      authorName: 'Grace Namukasa',
      stageLabel: 'Week 22',
      topic: 'Nutrition',
      content:
          'Adding groundnut sauce with dodo and a small orange after lunch really helped my energy this week. What local iron-rich meals are other mamas enjoying?',
      timeAgo: '2h',
      avatarAsset: 'assets/images/dr-grace.jpg',
      likesCount: 14,
      replies: [
        CommunityReply(
          id: 'rep-1',
          authorName: 'Amina K.',
          text: 'Mukene with nakati and sweet potatoes has been my favourite!',
          timeAgo: '1h',
          avatarAsset: 'assets/images/crushing_it_belly.jpg',
        ),
      ],
    ),
    const CommunityPost(
      id: 'post-2',
      authorName: 'Resty N.',
      stageLabel: 'Week 31',
      topic: 'Clinic Tips',
      content:
          'Reminder to pack your maternity card and a bottle of boiled water before antenatal morning visits at Kawempe. Arriving before 8 AM made the queue much faster.',
      timeAgo: '5h',
      avatarAsset: 'assets/images/midwife-sarah.jpg',
      likesCount: 21,
      replies: [],
    ),
    const CommunityPost(
      id: 'post-3',
      authorName: 'Anonymous Mama',
      stageLabel: 'New Mom',
      topic: 'Support',
      content:
          'My baby is 3 weeks old and night feeds feel exhausting sometimes. Sending love to every mama awake tonight — we are doing our best.',
      timeAgo: '1d',
      likesCount: 32,
      isAnonymous: true,
      replies: [
        CommunityReply(
          id: 'rep-2',
          authorName: 'Brenda M.',
          text: 'You are doing wonderfully, Mama! Resting whenever baby sleeps helped me so much.',
          timeAgo: '19h',
          avatarAsset: 'assets/images/avatar-sarah.jpg',
        ),
      ],
    ),
  ];

  void addPost({
    required String authorName,
    required String stageLabel,
    required String topic,
    required String content,
    required bool isAnonymous,
  }) {
    final cleaned = content.trim();
    if (cleaned.isEmpty) return;
    final post = CommunityPost(
      id: 'post-${DateTime.now().millisecondsSinceEpoch}',
      authorName: isAnonymous ? 'Anonymous Mama' : authorName,
      stageLabel: stageLabel,
      topic: topic,
      content: cleaned,
      timeAgo: 'Just now',
      avatarAsset: isAnonymous ? null : 'assets/images/avatar-sarah.jpg',
      isAnonymous: isAnonymous,
    );
    state = [post, ...state];
  }

  void toggleLike(String postId) {
    state = [
      for (final post in state)
        if (post.id == postId)
          post.copyWith(
            isLiked: !post.isLiked,
            likesCount: post.isLiked ? post.likesCount - 1 : post.likesCount + 1,
          )
        else
          post,
    ];
  }

  void addReply({
    required String postId,
    required String authorName,
    required String text,
  }) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    final reply = CommunityReply(
      id: 'rep-${DateTime.now().millisecondsSinceEpoch}',
      authorName: authorName,
      text: cleaned,
      timeAgo: 'Just now',
      avatarAsset: 'assets/images/avatar-sarah.jpg',
    );
    state = [
      for (final post in state)
        if (post.id == postId)
          post.copyWith(replies: [...post.replies, reply])
        else
          post,
    ];
  }
}

final communityForumProvider =
    StateNotifierProvider<CommunityForumNotifier, List<CommunityPost>>((ref) {
  return CommunityForumNotifier();
});

class MaternalSavingsState {
  const MaternalSavingsState({
    required this.goalUgx,
    required this.entries,
  });

  final int goalUgx;
  final List<SavingsEntry> entries;

  int get totalSavedUgx => entries.fold(0, (sum, e) => sum + e.amountUgx);

  double get progress =>
      goalUgx <= 0 ? 0.0 : (totalSavedUgx / goalUgx).clamp(0.0, 1.0);
}

class MaternalSavingsNotifier extends StateNotifier<MaternalSavingsState> {
  MaternalSavingsNotifier()
      : super(
          MaternalSavingsState(
            goalUgx: 350000,
            entries: [
              SavingsEntry(
                id: 'sav-1',
                amountUgx: 80000,
                note: 'Antenatal & scan reserve',
                channel: 'Mobile Money',
                recordedAt: DateTime.now().subtract(const Duration(days: 12)),
              ),
              SavingsEntry(
                id: 'sav-2',
                amountUgx: 65000,
                note: 'Birth bag & clinic transport',
                channel: 'Cash Box',
                recordedAt: DateTime.now().subtract(const Duration(days: 4)),
              ),
            ],
          ),
        );

  void addDeposit({
    required int amountUgx,
    required String note,
    required String channel,
  }) {
    if (amountUgx <= 0) return;
    final entry = SavingsEntry(
      id: 'sav-${DateTime.now().millisecondsSinceEpoch}',
      amountUgx: amountUgx,
      note: note.trim().isEmpty ? 'Maternal care savings' : note.trim(),
      channel: channel,
      recordedAt: DateTime.now(),
    );
    state = MaternalSavingsState(
      goalUgx: state.goalUgx,
      entries: [entry, ...state.entries],
    );
  }

  void updateGoal(int newGoalUgx) {
    if (newGoalUgx <= 0) return;
    state = MaternalSavingsState(
      goalUgx: newGoalUgx,
      entries: state.entries,
    );
  }
}

final maternalSavingsProvider =
    StateNotifierProvider<MaternalSavingsNotifier, MaternalSavingsState>((ref) {
  return MaternalSavingsNotifier();
});

class PolicyApplicationsNotifier extends StateNotifier<List<PolicyApplication>> {
  PolicyApplicationsNotifier(this._ref) : super(const []);

  final Ref _ref;

  static const List<InsurancePlanOption> plans = [
    InsurancePlanOption(
      id: 'mama-basic',
      name: 'Mama Care Basic',
      monthlyUgx: 'UGX 18,000 / mo',
      summary: 'Essential antenatal visits, lab checks, and safe facility delivery.',
      highlights: [
        '4 antenatal clinic check-ups',
        'Routine blood & urine tests',
        'Normal facility delivery cover',
      ],
      accentHex: 0xFFE5F7F0,
    ),
    InsurancePlanOption(
      id: 'mama-plus',
      name: 'Mama & Baby Plus',
      monthlyUgx: 'UGX 35,000 / mo',
      summary: 'Full maternity, C-section protection, and 12 months of newborn care.',
      highlights: [
        'All antenatal + ultrasound scans',
        'Normal & C-section delivery cover',
        'Postnatal + newborn immunisation visits',
      ],
      accentHex: 0xFFFFF4CC,
    ),
    InsurancePlanOption(
      id: 'mama-emergency',
      name: 'Safe Referral Rider',
      monthlyUgx: 'UGX 9,500 / mo',
      summary: 'Emergency clinic transport & urgent obstetric referral support.',
      highlights: [
        '24/7 emergency transport support',
        'Partner hospital referral coordination',
      ],
      accentHex: 0xFFFDE5E1,
    ),
  ];

  Future<void> submitApplication({
    required String fullName,
    required String phone,
    required String district,
    required String planName,
  }) async {
    final app = PolicyApplication(
      id: 'pol-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      phone: phone.trim(),
      district: district.trim(),
      planName: planName,
      submittedAt: DateTime.now(),
    );
    state = [app, ...state];
    await _ref.read(syncServiceProvider).enqueueMutation(
      entityType: 'insurance_policy_application',
      entityId: app.id,
      action: 'create',
      payload: {
        'full_name': app.fullName,
        'district': app.district,
        'plan_name': app.planName,
        'submitted_at': app.submittedAt.toIso8601String(),
      },
    );
  }
}

final policyApplicationsProvider =
    StateNotifierProvider<PolicyApplicationsNotifier, List<PolicyApplication>>(
        (ref) {
  return PolicyApplicationsNotifier(ref);
});
