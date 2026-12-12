import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/providers/app_providers.dart';
import 'connect_models.dart';
import 'connect_provider.dart';
import '../../core/localization/tr.dart';

/// X-inspired Connect screen with centered DigiMama logo and two clean tabs:
/// 1. Community — Maternal peer forum where mothers share & support each other (+ FAB to post)
/// 2. Insurance — Maternal health coverage plans, UGX savings tracker, and policy application
class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({
    super.key,
    required this.onSelectTab,
  });

  final ValueChanged<DigiMamaNavTab> onSelectTab;

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _selectedTopic = 'All';
  final Set<String> _bookmarkedPostIds = {};
  final Set<String> _repostedPostIds = {};

  // Topic ids stay English; labels are translated where shown.
  static const _topics = ['All', 'Pregnancy', 'Nutrition', 'Clinic Tips', 'Support'];
  static const _postTopics = ['Pregnancy', 'Nutrition', 'Clinic Tips', 'Support'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatUgx(int amount) {
    return 'UGX ${NumberFormat('#,###').format(amount)}';
  }

  void _openComposePostSheet() {
    final textCtrl = TextEditingController();
    String topic = 'Pregnancy';
    bool anonymous = false;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('New Community Post'), style: DigiMamaTypography.cardTitle()),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('Cancel')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _postTopics.map((t) {
                final selected = topic == t;
                return ChoiceChip(
                  label: Text(tr(t)),
                  selected: selected,
                  onSelected: (_) => setSheetState(() => topic = t),
                  selectedColor: DigiMamaColors.charcoal,
                  backgroundColor: DigiMamaColors.canvas,
                  labelStyle: DigiMamaTypography.caption(
                    color: selected ? Colors.white : DigiMamaColors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textCtrl,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: tr('Share a question, tip, or update with other mamas...'),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: anonymous,
              onChanged: (v) => setSheetState(() => anonymous = v),
              activeColor: DigiMamaColors.primaryTeal,
              title: Text(
                tr('Post anonymously'),
                style: DigiMamaTypography.bodyMedium(),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                final text = textCtrl.text.trim();
                if (text.isEmpty) return;
                final profile = ref.read(userProfileProvider);
                final metrics = ref.read(pregnancyMetricsProvider);
                ref.read(communityForumProvider.notifier).addPost(
                      authorName: profile.preferredName,
                      stageLabel: 'Week ${metrics.completedWeeks}',
                      topic: topic,
                      content: text,
                      isAnonymous: anonymous,
                    );
                Navigator.of(ctx).pop();
              },
              child: Text(tr('Post to Community')),
            ),
          ],
        ),
      ),
    );
  }

  void _openRepliesSheet(CommunityPost post) {
    final replyCtrl = TextEditingController();
    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final livePost = sheetRef
                  .watch(communityForumProvider)
                  .where((p) => p.id == post.id)
                  .firstOrNull ??
              post;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('Replies ({count})', {'count': livePost.replies.length}),
                      style: DigiMamaTypography.cardTitle()),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(tr('Close')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DigiMamaColors.canvas,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(livePost.content, style: DigiMamaTypography.body()),
              ),
              const SizedBox(height: 12),
              if (livePost.replies.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr('No replies yet. Be the first to encourage this mama.'),
                    textAlign: TextAlign.center,
                    style: DigiMamaTypography.caption(),
                  ),
                )
              else
                ...livePost.replies.map(
                  (rep) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: DigiMamaColors.lightMint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAvatar(
                            authorName: rep.authorName,
                            avatarAsset: rep.avatarAsset,
                            radius: 15,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      rep.authorName,
                                      style: DigiMamaTypography.caption(
                                        color: DigiMamaColors.primaryTeal,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      rep.timeAgo,
                                      style: DigiMamaTypography.caption(),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(rep.text, style: DigiMamaTypography.body()),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: replyCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: tr('Write a supportive reply...'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () {
                      final txt = replyCtrl.text.trim();
                      if (txt.isEmpty) return;
                      final profile = ref.read(userProfileProvider);
                      ref.read(communityForumProvider.notifier).addReply(
                            postId: livePost.id,
                            authorName: profile.preferredName,
                            text: txt,
                          );
                      replyCtrl.clear();
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: DigiMamaColors.primaryTeal,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _openLogSavingsSheet() {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String channel = tr('Mobile Money');
    String? errorText;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('Log Maternal Savings'), style: DigiMamaTypography.cardTitle()),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('Cancel')),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: tr('Amount in UGX (e.g. 25000)'),
                prefixIcon: const Icon(Icons.savings_outlined),
                errorText: errorText,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: tr('Note (e.g. Delivery bag or clinic visit)'),
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [tr('Mobile Money'), tr('Cash Box'), tr('SACCO')].map((c) {
                final selected = channel == c;
                return ChoiceChip(
                  label: Text(c),
                  selected: selected,
                  onSelected: (_) => setSheetState(() => channel = c),
                  selectedColor: DigiMamaColors.charcoal,
                  backgroundColor: DigiMamaColors.canvas,
                  labelStyle: DigiMamaTypography.caption(
                    color: selected ? Colors.white : DigiMamaColors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final cleaned =
                    amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                final parsed = int.tryParse(cleaned) ?? 0;
                if (parsed <= 0) {
                  setSheetState(
                    () => errorText = tr('Please enter a valid amount in UGX.'),
                  );
                  return;
                }
                ref.read(maternalSavingsProvider.notifier).addDeposit(
                      amountUgx: parsed,
                      note: noteCtrl.text,
                      channel: channel,
                    );
                Navigator.of(ctx).pop();
              },
              child: Text(tr('Save Deposit')),
            ),
          ],
        ),
      ),
    );
  }

  void _openPolicyApplicationSheet({String? preselectedPlan}) {
    final profile = ref.read(userProfileProvider);
    final nameCtrl = TextEditingController(text: profile.preferredName);
    final phoneCtrl = TextEditingController(
      text: profile.phone.isEmpty ? '+256 700 123 456' : profile.phone,
    );
    final districtCtrl = TextEditingController(text: profile.location);
    String selectedPlan = preselectedPlan ??
        PolicyApplicationsNotifier.plans.first.name;
    bool consent = true;
    String? formError;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    tr('Apply for Medical Health Policy'),
                    style: DigiMamaTypography.cardTitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('Close')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr('Select a maternal cover plan'),
              style: DigiMamaTypography.caption(
                color: DigiMamaColors.textSecondary,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PolicyApplicationsNotifier.plans.map((plan) {
                final selected = selectedPlan == plan.name;
                return ChoiceChip(
                  label: Text(plan.name),
                  selected: selected,
                  onSelected: (_) =>
                      setSheetState(() => selectedPlan = plan.name),
                  selectedColor: DigiMamaColors.primaryTeal,
                  backgroundColor: DigiMamaColors.canvas,
                  labelStyle: DigiMamaTypography.caption(
                    color: selected ? Colors.white : DigiMamaColors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: tr('Full name'),
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: tr('Phone number (+256 ...)'),
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: districtCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: tr('District / Town'),
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              activeColor: DigiMamaColors.primaryTeal,
              onChanged: (v) => setSheetState(() => consent = v ?? false),
              title: Text(
                tr('Save my application privately for partner insurer follow-up.'),
                style: DigiMamaTypography.caption(),
              ),
            ),
            if (formError != null) ...[
              Text(
                formError!,
                style: DigiMamaTypography.caption(
                  color: DigiMamaColors.urgentTitle,
                ),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().length < 7 ||
                    !consent) {
                  setSheetState(() {
                    formError =
                        tr('Please enter your name, valid phone number, and confirm consent.');
                  });
                  return;
                }
                await ref
                    .read(policyApplicationsProvider.notifier)
                    .submitApplication(
                      fullName: nameCtrl.text,
                      phone: phoneCtrl.text,
                      district: districtCtrl.text,
                      planName: selectedPlan,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      tr('Policy application saved offline and queued for partner insurer review.'),
                    ),
                  ),
                );
              },
              child: Text(tr('Submit Policy Application')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navConnect,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // X-Style Header: Centered DigiMama Logo + 2-Tab Bar (Community | Insurance)
            Container(
              color: DigiMamaColors.surfaceWhite,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: Center(
                      child: Image.asset(
                        'assets/images/Mother-and-Baby-Embrace-Logo.png',
                        width: 38,
                        height: 38,
                        fit: BoxFit.contain,
                        semanticLabel: tr('DigiMama logo'),
                      ),
                    ),
                  ),
                  TabBar(
                    controller: _tabController,
                    labelColor: DigiMamaColors.textHeading,
                    unselectedLabelColor: DigiMamaColors.textSecondary,
                    labelStyle: DigiMamaTypography.bodyMedium().copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                    unselectedLabelStyle: DigiMamaTypography.bodyMedium()
                        .copyWith(fontWeight: FontWeight.w500, fontSize: 14.5),
                    indicatorColor: DigiMamaColors.primaryTeal,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    dividerColor: DigiMamaColors.borderSubtle,
                    tabs: [
                      Tab(text: strings.communityTab),
                      Tab(text: strings.insuranceTab),
                    ],
                  ),
                ],
              ),
            ),

            // Swipeable Tab Content + Floating + Compose Button safely above bottom nav
            Expanded(
              child: Stack(
                children: [
                  TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCommunityTab(),
                      _buildInsuranceTab(),
                    ],
                  ),
                  if (_tabController.index == 0)
                    Positioned(
                      right: 18,
                      bottom: 16,
                      child: Semantics(
                        button: true,
                        label: 'New community post',
                        child: FloatingActionButton(
                          heroTag: 'connect_new_post_fab',
                          onPressed: _openComposePostSheet,
                          backgroundColor: DigiMamaColors.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shape: const CircleBorder(),
                          child: const Icon(Icons.add_rounded, size: 30),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Floating Black Rounded Bottom Navigation Bar
            DigiMamaFloatingBottomNav(
              activeTab: DigiMamaNavTab.learn,
              onSelect: widget.onSelectTab,
              labels: navLabels,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityTab() {
    final allPosts = ref.watch(communityForumProvider);
    final posts = _selectedTopic == 'All'
        ? allPosts
        : allPosts.where((p) => p.topic == _selectedTopic).toList();

    return ColoredBox(
      color: Colors.white,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          // Clean flat topic strip with hairline divider
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFEFF3F4), width: 1),
              ),
            ),
            child: SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _topics.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final topic = _topics[idx];
                  final selected = _selectedTopic == topic;
                  return InkWell(
                    onTap: () => setState(() => _selectedTopic = topic),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF0F1419)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Center(
                        child: Text(
                          tr(topic),
                          style: DigiMamaTypography.caption(
                            color: selected
                                ? Colors.white
                                : const Color(0xFF536471),
                          ).copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          if (posts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
              child: Column(
                children: [
                  const Icon(
                    Icons.forum_outlined,
                    size: 40,
                    color: Color(0xFF536471),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No posts yet',
                    style: DigiMamaTypography.cardTitle(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap + to start a conversation with other mamas.',
                    textAlign: TextAlign.center,
                    style: DigiMamaTypography.caption(
                      color: const Color(0xFF536471),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final post in posts) _buildXPostRow(post),
        ],
      ),
    );
  }

  Widget _buildAvatar({
    required String authorName,
    String? avatarAsset,
    bool isAnonymous = false,
    double radius = 20,
  }) {
    final diameter = radius * 2;
    if (isAnonymous) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFEFF3F4),
        child: Icon(
          Icons.shield_outlined,
          size: radius * 0.9,
          color: const Color(0xFF536471),
        ),
      );
    }
    if (avatarAsset != null && avatarAsset.isNotEmpty) {
      return ClipOval(
        child: Image.asset(
          avatarAsset,
          width: diameter,
          height: diameter,
          fit: BoxFit.cover,
          semanticLabel: '$authorName profile photo',
        ),
      );
    }
    final initial = authorName.isNotEmpty ? authorName[0].toUpperCase() : 'M';
    return CircleAvatar(
      radius: radius,
      backgroundColor: DigiMamaColors.lightMint,
      child: Text(
        initial,
        style: DigiMamaTypography.bodyMedium(
          color: DigiMamaColors.primaryTeal,
        ).copyWith(fontWeight: FontWeight.w700, fontSize: radius * 0.72),
      ),
    );
  }

  Widget _buildXPostRow(CommunityPost post) {
    final handle = post.isAnonymous
        ? '@anonymous'
        : '@${post.authorName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    final isBookmarked = _bookmarkedPostIds.contains(post.id);
    final isReposted = _repostedPostIds.contains(post.id);
    final repostCount = (post.likesCount ~/ 3) + (isReposted ? 1 : 0);
    final topicTag = '#${post.topic.replaceAll(' ', '')}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => _openRepliesSheet(post),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column: 40px circular profile photo
                _buildAvatar(
                  authorName: post.authorName,
                  avatarAsset: post.avatarAsset,
                  isAnonymous: post.isAnonymous,
                  radius: 20,
                ),
                const SizedBox(width: 11),
                // Right column: Header + Body + X Action Bar
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Single-line X-style header: Name + Verified + @handle · time + more
                      Row(
                        children: [
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    post.authorName,
                                    style: DigiMamaTypography.bodyMedium(
                                      color: const Color(0xFF0F1419),
                                    ).copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (!post.isAnonymous) ...[
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 15,
                                    color: Color(0xFF1D9BF0),
                                  ),
                                ],
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '$handle · ${post.timeAgo}',
                                    style: DigiMamaTypography.caption(
                                      color: const Color(0xFF536471),
                                    ).copyWith(fontSize: 13.5),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.more_vert_rounded,
                            size: 17,
                            color: Color(0xFF536471),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Clean post text + inline hashtag
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: post.content,
                              style: DigiMamaTypography.body(
                                color: const Color(0xFF0F1419),
                              ).copyWith(fontSize: 15, height: 1.38),
                            ),
                            TextSpan(
                              text: '  $topicTag',
                              style: DigiMamaTypography.body(
                                color: DigiMamaColors.primaryTeal,
                              ).copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // X-style bottom action bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _XActionButton(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: '${post.replies.length}',
                            onTap: () => _openRepliesSheet(post),
                          ),
                          _XActionButton(
                            icon: Icons.repeat_rounded,
                            label: '$repostCount',
                            active: isReposted,
                            activeColor: const Color(0xFF00BA7C),
                            onTap: () => setState(() {
                              if (isReposted) {
                                _repostedPostIds.remove(post.id);
                              } else {
                                _repostedPostIds.add(post.id);
                              }
                            }),
                          ),
                          _XActionButton(
                            icon: post.isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            label: '${post.likesCount}',
                            active: post.isLiked,
                            activeColor: const Color(0xFFF91880),
                            onTap: () => ref
                                .read(communityForumProvider.notifier)
                                .toggleLike(post.id),
                          ),
                          _XActionButton(
                            icon: isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            active: isBookmarked,
                            activeColor: DigiMamaColors.primaryTeal,
                            onTap: () => setState(() {
                              if (isBookmarked) {
                                _bookmarkedPostIds.remove(post.id);
                              } else {
                                _bookmarkedPostIds.add(post.id);
                              }
                            }),
                          ),
                          _XActionButton(
                            icon: Icons.share_outlined,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(tr('Post link copied to share.')),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F4)),
      ],
    );
  }

  Widget _buildInsuranceTab() {
    final savings = ref.watch(maternalSavingsProvider);
    final applications = ref.watch(policyApplicationsProvider);
    final percent = (savings.progress * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        // 1. Maternal Health Insurance Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: DigiMamaColors.mintPanelGradient,
            borderRadius: BorderRadius.circular(26),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Maternal Health Insurance'),
                          style: DigiMamaTypography.cardTitle(
                            color: Colors.white,
                          ).copyWith(fontSize: 17),
                        ),
                        Text(
                          applications.isEmpty
                              ? tr('Protect antenatal, delivery & newborn care')
                              : tr('Application saved ({planName})', {'planName': applications.first.planName}),
                          style: DigiMamaTypography.caption(
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _openPolicyApplicationSheet(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DigiMamaColors.charcoal,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.assignment_outlined, size: 18),
                  label: Text(tr('Apply for Medical Health Policy')),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. Maternal Savings Tracker Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: DigiMamaColors.butterCard,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.savings_outlined,
                            color: DigiMamaColors.charcoal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Maternal Savings Tracker'),
                                style: DigiMamaTypography.bodyMedium()
                                    .copyWith(fontWeight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Goal: ${_formatUgx(savings.goalUgx)}',
                                style: DigiMamaTypography.caption(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.lightMint,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$percent%',
                      style: DigiMamaTypography.caption(
                        color: DigiMamaColors.primaryTeal,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _formatUgx(savings.totalSavedUgx),
                style: DigiMamaTypography.heroTitle().copyWith(fontSize: 24),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: savings.progress.clamp(0.05, 1.0),
                  minHeight: 10,
                  backgroundColor: DigiMamaColors.canvas,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    DigiMamaColors.primaryTeal,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...savings.entries.take(3).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: DigiMamaColors.primaryTeal,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${entry.note} · ${entry.channel}',
                              style: DigiMamaTypography.caption(
                                color: DigiMamaColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatUgx(entry.amountUgx),
                            style: DigiMamaTypography.caption(
                              color: DigiMamaColors.primaryTeal,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openLogSavingsSheet,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr('Log Savings Deposit')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 46),
                    shape: const StadiumBorder(),
                    foregroundColor: DigiMamaColors.primaryTeal,
                    side: const BorderSide(color: DigiMamaColors.primaryTeal),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 3. Medical Health Policy Plans Section
        Text(
          tr('MEDICAL HEALTH POLICIES'),
          style: DigiMamaTypography.overline(),
        ),
        const SizedBox(height: 10),

        ...PolicyApplicationsNotifier.plans.map((plan) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: DigiMamaShadows.softCard,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          plan.name,
                          style: DigiMamaTypography.cardTitle()
                              .copyWith(fontSize: 16.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Color(plan.accentHex),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          plan.monthlyUgx,
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.charcoal,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    plan.summary,
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...plan.highlights.map(
                    (h) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: DigiMamaColors.primaryTeal,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(h, style: DigiMamaTypography.caption()),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => _openPolicyApplicationSheet(
                        preselectedPlan: plan.name,
                      ),
                      child: Text(tr('Apply for {planName}', {'planName': plan.name})),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        if (applications.isNotEmpty) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DigiMamaColors.lightMint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: DigiMamaColors.primaryTeal,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr('Saved locally: {planName} for {fullName}. Pending partner insurer review when connected.', {'planName': applications.first.planName, 'fullName': applications.first.fullName}),
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.deepTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _XActionButton extends StatelessWidget {
  const _XActionButton({
    required this.icon,
    this.label,
    this.active = false,
    this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String? label;
  final bool active;
  final Color? activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active
        ? (activeColor ?? const Color(0xFF0F1419))
        : const Color(0xFF536471);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(
                label!,
                style: DigiMamaTypography.caption(
                  color: color,
                ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
