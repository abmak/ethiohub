import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/remote_image.dart';
import 'chat_screen.dart';
import 'post_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String username;
  const UserProfileScreen({super.key, required this.username});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;
  bool following = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await context.read<AppState>().loadProfile(widget.username);
      if (!mounted) return;
      setState(() {
        data = result;
        following = result['user']?['isFollowing'] as bool? ?? false;
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = data == null ? null : UserProfile.fromJson(Map<String, dynamic>.from(data!['user'] as Map));
    final posts = (data?['posts'] as List? ?? []).cast<Map<String, dynamic>>();
    final events = (data?['events'] as List? ?? []).cast<Map<String, dynamic>>();
    final badges = (data?['user']?['badges'] as List? ?? []).cast<Map<String, dynamic>>();

    return Scaffold(
      appBar: AppBar(
        title: Text('@${widget.username}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () => showModalBottomSheet(
              context: context,
              builder: (_) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.flag_outlined, color: AppColors.coral),
                      title: const Text('Report account'),
                      onTap: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('Report sent to the moderation team.')));
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.block, color: AppColors.coral),
                      title: const Text('Block account'),
                      onTap: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('Account blocked.')));
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : error != null || user == null
              ? EmptyState(icon: Icons.person_off_outlined, title: 'Profile unavailable', message: error ?? '')
              : ListView(
                  children: [
                    SizedBox(
                      height: 130,
                      width: double.infinity,
                      child: RemoteImage(
                        url: user.coverUrl,
                        fallback: AppImages.forCategory(null, seed: user.username),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(AppSpacing.lg, -36),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 4),
                                  ),
                                  child: Avatar(url: user.avatarUrl, name: user.fullName, size: 84),
                                ),
                                const Spacer(),
                                if (user.isPrivate)
                                  const TagPill(text: 'Private', icon: Icons.lock_outline)
                                else
                                  const SizedBox.shrink(),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(user.fullName,
                                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                                ),
                                if (user.isVerified) ...[const SizedBox(width: 5), const VerifiedBadge(size: 17)],
                              ],
                            ),
                            Text('@${user.username}${user.profession != null ? ' · ${user.profession}' : ''}',
                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                            if (user.bio.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(user.bio, style: const TextStyle(fontSize: 13.5, height: 1.45)),
                            ],
                            if (user.location != null) ...[
                              const SizedBox(height: 6),
                              Row(children: [
                                const Icon(Icons.place_outlined, size: 14, color: AppColors.textSecondary),
                                const SizedBox(width: 4),
                                Text(user.location!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ]),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _stat('${user.followers}', 'Followers'),
                                _stat('${user.following}', 'Following'),
                                _stat('${user.postCount}', 'Posts'),
                                _stat('${events.length}', 'Events'),
                              ],
                            ),
                            if (user.interests.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: user.interests.map((i) => TagPill(text: i, color: AppColors.accent)).toList(),
                              ),
                            ],
                            if (badges.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: badges
                                    .map((b) => TagPill(
                                          text: b['name'] as String? ?? '',
                                          color: AppColors.warning,
                                          icon: Icons.workspace_premium_outlined,
                                        ))
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () async {
                                      final result = await context.read<AppState>().followUser(user.id);
                                      if (mounted) setState(() => following = result);
                                    },
                                    icon: Icon(following ? Icons.check : Icons.person_add_alt_1, size: 18),
                                    label: Text(following ? 'Unfollow' : 'Follow'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      try {
                                        final id = await context.read<AppState>().startConversation(user.id);
                                        if (!context.mounted) return;
                                        Navigator.push(context,
                                            MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id, title: user.fullName)));
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                        }
                                      }
                                    },
                                    icon: const Icon(Icons.chat_bubble_outline, size: 17),
                                    label: const Text('Message'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (posts.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 30),
                                child: Text('No public posts yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                              )
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 3,
                                  crossAxisSpacing: 3,
                                ),
                                itemCount: posts.length,
                                itemBuilder: (context, i) {
                                  final map = posts[i];
                                  final media = (map['media'] as List? ?? []);
                                  return GestureDetector(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PostDetailScreen(
                                          post: Post(
                                            id: map['id'] as String? ?? '',
                                            body: map['body'] as String? ?? '',
                                            media: media
                                                .map((m) => MediaItem.fromJson(Map<String, dynamic>.from(m as Map)))
                                                .toList(),
                                            createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
                                                DateTime.now(),
                                            author: MiniUser(
                                              id: user.id,
                                              username: user.username,
                                              fullName: user.fullName,
                                              avatarUrl: user.avatarUrl,
                                            ),
                                            likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
                                            commentCount: (map['comment_count'] as num?)?.toInt() ?? 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                    child: media.isEmpty
                                        ? Container(
                                            color: AppColors.primary.withValues(alpha: 0.08),
                                            padding: const EdgeInsets.all(8),
                                            child: Text(map['body'] as String? ?? '',
                                                maxLines: 5,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 10.5)),
                                          )
                                        : RemoteImage(
                                            url: MediaItem.fromJson(Map<String, dynamic>.from(media.first as Map)).url,
                                            fallback: AppImages.pick(map['id'] as String? ?? ''),
                                          ),
                                  );
                                },
                              ),
                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      );
}
