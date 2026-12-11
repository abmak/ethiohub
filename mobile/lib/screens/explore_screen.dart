import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/remote_image.dart';
import 'communities_screen.dart';
import 'community_detail_screen.dart';
import 'event_details_screen.dart';
import 'post_detail_screen.dart';
import 'user_profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  String selectedCategory = 'All';

  static const categories = <({String label, String value, String photo})>[
    (label: 'All', value: 'all', photo: AppImages.city),
    (label: 'Music', value: 'music', photo: AppImages.music),
    (label: 'Tech', value: 'technology', photo: AppImages.tech),
    (label: 'Travel', value: 'travel', photo: AppImages.travel),
    (label: 'Sports', value: 'sports', photo: AppImages.sports),
    (label: 'Food', value: 'food', photo: AppImages.food),
  ];

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    Future.microtask(() async {
      await state.loadExplore();
      if (state.events.isEmpty) await state.loadEvents();
      if (state.communities.isEmpty) await state.loadCommunities();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _pickCategory(String label) {
    final category = categories.firstWhere((c) => c.label == label);
    setState(() => selectedCategory = label);
    context.read<AppState>().loadEvents(category: category.value == 'all' ? null : category.value);
  }

  void _openEvent(EventItem event) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final events = state.events;
    final posts = state.explore;
    final featured = events.isEmpty
        ? null
        : events.firstWhere((e) => e.isFeatured, orElse: () => events.first);
    final photoPosts = posts.where((p) => p.media.isNotEmpty).toList();
    final hosts = <String, MiniUser>{};
    for (final event in events) {
      final organizer = event.organizer;
      if (organizer != null && organizer.id != state.me?.id) hosts[organizer.id] = organizer;
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => state.loadExplore(q: _search.text),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 8, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Explore',
                              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                          Text('Events, photos and people around you',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.person_search_outlined,
                      tooltip: 'Find people',
                      onTap: () => _showSearchUsers(context),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 10, AppSpacing.lg, 4),
                child: AppSearchField(
                  hint: 'Search people, events, photos...',
                  controller: _search,
                  onSubmitted: (v) => state.loadExplore(q: v),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 10, AppSpacing.lg, 4),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final c = categories[i];
                    return _PhotoCategory(
                      label: c.label,
                      photo: c.photo,
                      selected: c.label == selectedCategory,
                      onTap: () => _pickCategory(c.label),
                    );
                  },
                ),
              ),
            ),
            if (featured != null) ...[
              const SliverToBoxAdapter(child: SectionHeader(title: 'Featured this week')),
              SliverToBoxAdapter(
                child: _FeaturedEventCard(event: featured, onTap: () => _openEvent(featured)),
              ),
            ],
            if (events.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Trending Events',
                  actionLabel: 'See all',
                  onAction: () => state.loadEvents(),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 246,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: events.take(8).length,
                    itemBuilder: (context, i) => _TrendingEventCard(
                      event: events[i],
                      onTap: () => _openEvent(events[i]),
                    ),
                  ),
                ),
              ),
            ],
            if (photoPosts.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: SectionHeader(title: 'Photo moments'),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 152,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: photoPosts.take(10).length,
                    itemBuilder: (context, i) {
                      final post = photoPosts[i];
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
                        ),
                        child: Container(
                          width: 130,
                          margin: const EdgeInsets.only(right: 10),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              RemoteImage(
                                url: post.media.first.url,
                                fallback: AppImages.pick('${post.id}${post.body}'),
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.center,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 8,
                                right: 8,
                                bottom: 8,
                                child: Row(
                                  children: [
                                    const Icon(Icons.favorite, size: 12, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text('${post.likeCount}',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            if (state.discover.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Recommended People',
                  actionLabel: 'See all',
                  onAction: () => _showSearchUsers(context),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 190,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: state.discover.take(8).length,
                    itemBuilder: (context, i) => _PeopleCard(user: state.discover[i]),
                  ),
                ),
              ),
            ],
            if (hosts.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionHeader(title: 'Hosts to follow')),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 126,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: hosts.length,
                    itemBuilder: (context, i) {
                      final host = hosts.values.toList()[i];
                      return _HostCard(host: host);
                    },
                  ),
                ),
              ),
            ],
            if (state.communities.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Communities near you',
                  actionLabel: 'See all',
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CommunitiesScreen()),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 146,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: state.communities.take(8).length,
                    itemBuilder: (context, i) => _CommunityImageCard(community: state.communities[i]),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: SoftCard(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunitiesScreen())),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.groups_2_outlined, color: AppColors.green, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Find your people', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('Join a community and share your moments',
                              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SectionHeader(title: 'Trending now')),
            if (posts.isEmpty)
              const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.explore_outlined,
                  title: 'Nothing to explore yet',
                  message: 'Posts from the community will appear here.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: posts.length,
                  itemBuilder: (context, i) => _ExploreTile(post: posts[i], index: i),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }

  void _showSearchUsers(BuildContext context) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: AppSearchField(
            hint: 'Search people by name or interest',
            controller: TextEditingController(),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
        ),
      ),
    );
    if (value == null || value.trim().isEmpty || !context.mounted) return;
    final users = await context.read<AppState>().searchUsers(value);
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => ListView(
        children: users
            .map((u) => ListTile(
                  leading: Avatar(url: u.avatarUrl, name: u.fullName, size: 40),
                  title: Text(u.fullName),
                  subtitle: Text('@${u.username}${u.profession != null ? ' · ${u.profession}' : ''}'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(username: u.username)));
                  },
                ))
            .toList(),
      ),
    );
  }
}

class _PhotoCategory extends StatelessWidget {
  final String label;
  final String photo;
  final bool selected;
  final VoidCallback onTap;

  const _PhotoCategory({
    required this.label,
    required this.photo,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 68,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: 2.2),
              ),
              child: ClipOval(child: Image.asset(photo, fit: BoxFit.cover)),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedEventCard extends StatelessWidget {
  final EventItem event;
  final VoidCallback onTap;

  const _FeaturedEventCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 210,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.field,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RemoteImage(
              url: event.coverUrl,
              fallback: AppImages.forCategory(event.category, seed: event.title),
              showErrorHint: true,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 12,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.local_fire_department_rounded, size: 13, color: Colors.white),
                        SizedBox(width: 4),
                        Text('FEATURED',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(event.category.toUpperCase(),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.2)),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.white70),
                      const SizedBox(width: 5),
                      Text('${shortDate(event.startsAt)} · ${clockTime(event.startsAt)}',
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                      const SizedBox(width: 10),
                      const Icon(Icons.people_outline, size: 13, color: Colors.white70),
                      const SizedBox(width: 4),
                      Text('${event.attendeeCount} going',
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 13, color: Colors.white70),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          [event.venueName, event.city].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                        ),
                      ),
                      if (event.isPaid)
                        Text(money(event.price, currency: event.currency),
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))
                      else
                        const Text('Free entry',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendingEventCard extends StatelessWidget {
  final EventItem event;
  final VoidCallback onTap;

  const _TrendingEventCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 232,
        margin: const EdgeInsets.only(right: 12),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 132,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RemoteImage(
                    url: event.coverUrl,
                    fallback: AppImages.forCategory(event.category, seed: event.title),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
                        ),
                      ),
                    ),
                  ),
                  if (event.rating != null)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 13, color: AppColors.warning),
                            const SizedBox(width: 3),
                            Text('${event.rating}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(event.category.toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.25)),
                  const SizedBox(height: 5),
                  Text('${shortDate(event.startsAt)} · ${clockTime(event.startsAt)}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text([event.venueName, event.city].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.people_outline, size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text('${event.attendeeCount} going',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      const Spacer(),
                      Text(event.isPaid ? money(event.price, currency: event.currency) : 'Free',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HostCard extends StatelessWidget {
  final MiniUser host;
  const _HostCard({required this.host});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => UserProfileScreen(username: host.username)),
      ),
      child: Container(
        width: 116,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Avatar(url: host.avatarUrl, name: host.fullName, size: 52, ring: true),
            const SizedBox(height: 7),
            Text(host.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            const SizedBox(height: 2),
            const Text('Event host', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _CommunityImageCard extends StatelessWidget {
  final Community community;
  const _CommunityImageCard({required this.community});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => CommunityDetailScreen(slug: community.slug.isEmpty ? community.id : community.slug)),
      ),
      child: Container(
        width: 186,
        margin: const EdgeInsets.only(right: 12),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: AppColors.field,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RemoteImage(
              url: community.coverUrl,
              fallback: AppImages.forCategory(community.category, seed: community.name),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(community.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.group_outlined, size: 12, color: Colors.white70),
                      const SizedBox(width: 4),
                      Text('${community.memberCount} members',
                          style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                      if (community.isMember) ...[
                        const Spacer(),
                        const Icon(Icons.check_circle, size: 13, color: Colors.white),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeopleCard extends StatelessWidget {
  final UserProfile user;
  const _PeopleCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Container(
      width: 146,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => UserProfileScreen(username: user.username)),
            ),
            child: Avatar(url: user.avatarUrl, name: user.fullName, size: 56),
          ),
          const SizedBox(height: 8),
          Text(user.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 2),
          Text(
            user.profession ?? '@${user.username}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: PillButton(
              label: user.isFollowing ? 'Unfollow' : 'Follow',
              filled: !user.isFollowing,
              expanded: true,
              onTap: () async {
                final following = await state.followUser(user.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(following ? 'Following @${user.username}' : 'Unfollowed')),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreTile extends StatelessWidget {
  final Post post;
  final int index;
  const _ExploreTile({required this.post, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final tag = post.hashtags.isEmpty ? null : post.hashtags.first;
    final fallback = AppImages.forCategory(tag, seed: '${post.id}-$index');
    final caption = post.body.trim().isEmpty ? '#${post.hashtags.join(' #')}' : post.body;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RemoteImage(
              url: post.media.isEmpty ? null : post.media.first.url,
              fallback: fallback,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600, height: 1.25)),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.white, size: 12),
                      const SizedBox(width: 3),
                      Text('${post.likeCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Flexible(
                        child: Text('@${post.author.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 10)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
