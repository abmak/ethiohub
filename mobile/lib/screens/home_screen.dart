import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/post_card.dart';
import '../widgets/story_bar.dart';
import 'messages_screen.dart';
import 'notifications_screen.dart';
import 'post_detail_screen.dart';
import 'splash_screen.dart';
import 'user_profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => state.loadHome(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 6, 6, 2),
                child: Row(
                  children: [
                    const BrandMark(size: 30),
                    const SizedBox(width: 8),
                    const Text('EthioHub',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.notifications_none_rounded,
                      badge: state.unreadNotifications,
                      tooltip: 'Notifications',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                    ),
                    CircleIconButton(
                      icon: Icons.near_me_outlined,
                      badge: state.unreadMessages,
                      tooltip: 'Messages',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen())),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: StoryBar(
                stories: state.stories,
                me: UserProfileLite(avatarUrl: me?.avatarUrl, name: me?.fullName ?? 'You'),
                onAddStory: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Open the + button to share a story or a post.')),
                  );
                },
                onOpen: (group) => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => StoryViewer(group: group)),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 6)),
            if (state.feed.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.dynamic_feed_outlined,
                  title: 'Your feed is quiet',
                  message: 'Follow people and communities, or create your first post.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 96),
                sliver: SliverList.builder(
                  itemCount: state.feed.length,
                  itemBuilder: (context, i) {
                    final post = state.feed[i];
                    return PostCard(
                      post: post,
                      onLike: () => state.toggleLike(post),
                      onBookmark: () => state.toggleBookmark(post),
                      onComment: () => _openPost(context, post),
                      onOpenPost: () => _openPost(context, post),
                      onShare: () => _share(context, post),
                      onMore: () => _more(context, post),
                      onOpenProfile: () => _openProfile(context, post),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openPost(BuildContext context, Post post) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));
  }

  void _openProfile(BuildContext context, Post post) {
    if (post.author.id == context.read<AppState>().me?.id) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(username: post.author.username)),
    );
  }

  void _share(BuildContext context, Post post) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Share post', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.link, color: AppColors.primary),
              title: const Text('Copy link'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied to clipboard')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
              title: const Text('Send in a message'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _more(BuildContext context, Post post) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: const Text('Save post'),
              onTap: () {
                Navigator.pop(context);
                context.read<AppState>().toggleBookmark(post);
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: AppColors.coral),
              title: const Text('Report post'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Report sent to the moderation team.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
