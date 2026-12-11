import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';
import 'user_profile_screen.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  List<Map<String, dynamic>> requests = [];
  final _search = TextEditingController();
  List<UserProfile> results = [];
  bool searching = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await context.read<AppState>().loadDiscover();
      await _loadRequests();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadRequests() async {
    try {
      final data = await context.read<AppState>().loadConnectionRequests();
      if (mounted) setState(() => requests = data);
    } catch (_) {}
  }

  Future<void> _searchNow(String value) async {
    if (value.trim().isEmpty) {
      setState(() => results = []);
      return;
    }
    setState(() => searching = true);
    try {
      final users = await context.read<AppState>().searchUsers(value.trim());
      if (mounted) setState(() => results = users);
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await state.loadDiscover();
          await _loadRequests();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 8, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Connect',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                    ),
                    CircleIconButton(
                      icon: Icons.person_add_alt_1_outlined,
                      badge: requests.length,
                      tooltip: 'Connection requests',
                      onTap: _showRequests,
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 10, AppSpacing.lg, 4),
                child: AppSearchField(
                  hint: 'Search people...',
                  controller: _search,
                  onSubmitted: _searchNow,
                ),
              ),
            ),
            if (searching)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                ),
              ),
            if (results.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SectionHeader(title: 'Search results')),
              SliverList.builder(
                itemCount: results.length,
                itemBuilder: (context, i) => _PersonRow(user: results[i]),
              ),
            ],
            if (state.discover.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'People You May Know',
                  actionLabel: 'See all',
                  onAction: () => _searchNow('a'),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 200,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: state.discover.take(8).length,
                    itemBuilder: (context, i) => _PersonCard(user: state.discover[i]),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SectionHeader(title: 'More people to follow')),
              SliverList.builder(
                itemCount: state.discover.length,
                itemBuilder: (context, i) => _PersonRow(user: state.discover[i]),
              ),
            ],
            if (state.discover.isEmpty && results.isEmpty && !searching)
              const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.people_outline,
                  title: 'No suggestions yet',
                  message: 'Add interests to your profile to get better matches.',
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }

  void _showRequests() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Connection requests',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (requests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text('No pending requests',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: requests.length,
                      itemBuilder: (context, i) {
                        final request = requests[i];
                        final user = UserProfile.fromJson(Map<String, dynamic>.from(request['user'] as Map));
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Avatar(url: user.avatarUrl, name: user.fullName, size: 44),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                    Text('@${user.username}',
                                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              PillButton(
                                label: 'Accept',
                                onTap: () async {
                                  await context.read<AppState>().respondToConnection(request['id'] as String, true);
                                  await _loadRequests();
                                  if (context.mounted) Navigator.pop(context);
                                },
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                onPressed: () async {
                                  await context.read<AppState>().respondToConnection(request['id'] as String, false);
                                  await _loadRequests();
                                  if (context.mounted) Navigator.pop(context);
                                },
                                icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                                tooltip: 'Decline',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  final UserProfile user;
  const _PersonCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Container(
      width: 148,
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
            child: Avatar(url: user.avatarUrl, name: user.fullName, size: 58),
          ),
          const SizedBox(height: 8),
          Text(user.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          const SizedBox(height: 2),
          Text(
            user.followers > 0 ? '${user.followers} followers' : '@${user.username}',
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

class _PersonRow extends StatelessWidget {
  final UserProfile user;
  const _PersonRow({required this.user});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => UserProfileScreen(username: user.username)),
            ),
            child: Avatar(url: user.avatarUrl, name: user.fullName, size: 46),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    if (user.isVerified) ...[const SizedBox(width: 3), const VerifiedBadge(size: 13)],
                  ],
                ),
                Text(
                  user.profession ?? (user.followers > 0 ? '${user.followers} followers' : '@${user.username}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () async {
              try {
                final id = await state.startConversation(user.id);
                if (!context.mounted) return;
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id, title: user.fullName)));
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            tooltip: 'Message',
            visualDensity: VisualDensity.compact,
          ),
          PillButton(
            label: user.isFollowing ? 'Unfollow' : 'Follow',
            filled: !user.isFollowing,
            onTap: () async {
              final following = await state.followUser(user.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(following ? 'Following @${user.username}' : 'Unfollowed')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
