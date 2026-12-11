import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/event_card.dart';
import '../widgets/remote_image.dart';
import 'communities_screen.dart';
import 'edit_profile_screen.dart';
import 'event_details_screen.dart';
import 'my_events_screen.dart';
import 'post_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this);
  Map<String, dynamic>? data;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final username = state.me?.username;
    if (username == null) return;
    try {
      final result = await state.loadProfile(username);
      await state.loadMyEvents();
      await state.loadSaved();
      if (!mounted) return;
      setState(() {
        data = result;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(child: _header(context, state, me)),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  controller: tabs,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_on_outlined, size: 21)),
                    Tab(icon: Icon(Icons.bookmark_border, size: 21)),
                    Tab(icon: Icon(Icons.local_activity_outlined, size: 21)),
                    Tab(icon: Icon(Icons.groups_2_outlined, size: 21)),
                  ],
                ),
              ),
            ),
          ],
          body: loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : TabBarView(
                  controller: tabs,
                  children: [
                    _postsGrid(context, _posts()),
                    _postsGrid(context, state.savedPosts),
                    _eventsList(context, state.myEvents),
                    _communitiesList(),
                  ],
                ),
        ),
      ),
    );
  }

  List<Post> _posts() {
    final list = (data?['posts'] as List? ?? []);
    return list.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      return Post(
        id: map['id'] as String? ?? '',
        body: map['body'] as String? ?? '',
        media: (map['media'] as List? ?? [])
            .map((m) => MediaItem.fromJson(Map<String, dynamic>.from(m as Map)))
            .toList(),
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
        author: MiniUser(
          id: map['author_id'] as String? ?? '',
          username: data?['user']?['username'] as String? ?? '',
          fullName: data?['user']?['fullName'] as String? ?? '',
          avatarUrl: data?['user']?['avatarUrl'] as String?,
        ),
        likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
        commentCount: (map['comment_count'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  Widget _header(BuildContext context, AppState state, UserProfile? me) {
    final badges = (data?['user']?['badges'] as List? ?? []).cast<Map<String, dynamic>>();
    final user = data?['user'] as Map<String, dynamic>?;
    int stat(String key, int fallback) => (user?[key] as num?)?.toInt() ?? fallback;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 8, AppSpacing.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Profile',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
              ),
              CircleIconButton(
                icon: Icons.settings_outlined,
                tooltip: 'Settings',
                onTap: () => _settings(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [AppColors.primary, AppColors.accent]),
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Avatar(url: me?.avatarUrl, name: me?.fullName ?? 'You', size: 76),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(me?.fullName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                        ),
                        if (me?.isVerified == true) ...[const SizedBox(width: 5), const VerifiedBadge(size: 17)],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.field, borderRadius: BorderRadius.circular(20)),
                      child: Text('@${me?.username ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ),
                    if ((me?.profession ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(me!.profession!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _stat('${stat('postCount', me?.postCount ?? state.counts.posts)}', 'Posts'),
              _stat('${stat('followers', me?.followers ?? state.counts.followers)}', 'Followers'),
              _stat('${stat('following', me?.following ?? state.counts.following)}', 'Following'),
            ],
          ),
          if ((me?.bio ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(me!.bio, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.45)),
          ],
          if ((me?.location ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(me!.location!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()))
                          .then((_) => _load()),
                  child: const Text('Edit Profile'),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEventsScreen())),
                child: Container(
                  width: 46,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(Icons.confirmation_number_outlined, size: 20, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 82,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _highlight(Icons.local_activity_outlined, 'Events', () => tabs.animateTo(2)),
                _highlight(Icons.bookmark_border, 'Saved', () => tabs.animateTo(1)),
                _highlight(Icons.groups_2_outlined, 'Communities', () => tabs.animateTo(3)),
                _highlight(Icons.grid_on_outlined, 'Posts', () => tabs.animateTo(0)),
              ],
            ),
          ),
          if (badges.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 30,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: badges
                    .map((b) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: TagPill(
                            text: b['name'] as String? ?? 'Badge',
                            color: AppColors.warning,
                            icon: Icons.workspace_premium_outlined,
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _highlight(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.accent],
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 1),
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      );

  Widget _postsGrid(BuildContext context, List<Post> posts) {
    if (posts.isEmpty) {
      return const EmptyState(
        icon: Icons.photo_library_outlined,
        title: 'Nothing here yet',
        message: 'Your posts and saved content will appear here.',
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
      itemCount: posts.length,
      itemBuilder: (context, i) {
        final post = posts[i];
        return GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post))),
          child: post.media.isEmpty
              ? Container(
                  color: AppColors.primarySoft,
                  padding: const EdgeInsets.all(8),
                  child: Text(post.body,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500)),
                )
              : RemoteImage(
                  url: post.media.first.url,
                  fallback: AppImages.pick('${post.id}${post.body}'),
                ),
        );
      },
    );
  }

  Widget _eventsList(BuildContext context, List<EventItem> events) {
    if (events.isEmpty) {
      return const EmptyState(
        icon: Icons.event_note_outlined,
        title: 'No events yet',
        message: 'Events you join or organise appear here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 12),
      itemCount: events.length,
      itemBuilder: (context, i) => EventCard(
        event: events[i],
        compact: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: events[i].id))),
      ),
    );
  }

  Widget _communitiesList() {
    final list = (data?['communities'] as List? ?? []).cast<Map<String, dynamic>>();
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.groups_2_outlined,
        title: 'No communities yet',
        message: 'Join a community to find people with the same interests.',
        actionLabel: 'Browse communities',
        onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunitiesScreen())),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final c = Community.fromJson(list[i]);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups_2_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${c.memberCount} members', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
        );
      },
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Edit profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())).then((_) => _load());
              },
            ),
            ListTile(
              leading: const Icon(Icons.groups_2_outlined),
              title: const Text('Communities'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunitiesScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_none),
              title: const Text('Notification preferences'),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Notifications'),
                    content: const Text('Social activity and event reminders are on. Marketing messages are off.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.coral),
              title: const Text('Log out', style: TextStyle(color: AppColors.coral)),
              onTap: () {
                Navigator.pop(context);
                context.read<AppState>().logout();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar bar;
  _TabBarDelegate(this.bar);

  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 52;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
        color: AppColors.background,
        child: bar,
      );

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
