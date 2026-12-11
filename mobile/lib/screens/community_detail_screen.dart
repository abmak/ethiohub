import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/remote_image.dart';
import 'post_detail_screen.dart';

class CommunityDetailScreen extends StatefulWidget {
  final String slug;
  const CommunityDetailScreen({super.key, required this.slug});

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await context.read<AppState>().loadCommunityDetail(widget.slug);
      if (mounted) setState(() {
        data = result;
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final community = data == null ? null : Community.fromJson(Map<String, dynamic>.from(data!['community'] as Map));
    final members = (data?['members'] as List? ?? []).cast<Map<String, dynamic>>();
    final posts = (data?['posts'] as List? ?? []).cast<Map<String, dynamic>>();

    return Scaffold(
      appBar: AppBar(title: Text(community?.name ?? 'Community')),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : error != null || community == null
              ? EmptyState(icon: Icons.groups_2_outlined, title: 'Community unavailable', message: error ?? '')
              : ListView(
                  children: [
                    SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: RemoteImage(
                        url: community.coverUrl,
                        fallback: AppImages.forCategory(community.category, seed: community.name),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(community.name,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                              ),
                              FilledButton(
                                onPressed: () async {
                                  await context.read<AppState>().joinCommunity(community.id);
                                  await _load();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: community.isMember ? Colors.white : AppColors.primary,
                                  foregroundColor: community.isMember ? AppColors.primary : Colors.white,
                                  side: const BorderSide(color: AppColors.primary),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                                  minimumSize: const Size(0, 36),
                                ),
                                child: Text(community.isMember ? 'Joined' : 'Join',
                                    style: const TextStyle(fontSize: 12.5)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${community.memberCount} members · ${community.category}',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          Text(community.description, style: const TextStyle(fontSize: 13.5, height: 1.45)),
                        ],
                      ),
                    ),
                    const SectionHeader(title: 'Members'),
                    SizedBox(
                      height: 82,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                        itemCount: members.length,
                        itemBuilder: (context, i) {
                          final m = members[i];
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              children: [
                                Avatar(url: m['avatar_url'] as String?, name: m['full_name'] as String? ?? '', size: 46),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 56,
                                  child: Text(m['username'] as String? ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SectionHeader(title: 'Community feed'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      child: OutlinedButton.icon(
                        onPressed: () => _compose(context),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Write a post'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (posts.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: EmptyState(
                          icon: Icons.forum_outlined,
                          title: 'No posts yet',
                          message: 'Start the first discussion in this community.',
                        ),
                      )
                    else
                      ...posts.map((p) {
                        final map = Map<String, dynamic>.from(p);
                        return Container(
                          margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Avatar(url: map['avatar_url'] as String?, name: map['full_name'] as String? ?? 'Member', size: 30),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(map['full_name'] as String? ?? 'Member',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  ),
                                  Text('${map['like_count'] ?? 0} likes',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PostDetailScreen(
                                      post: Post(
                                        id: map['id'] as String? ?? '',
                                        body: map['body'] as String? ?? '',
                                        media: (map['media'] as List? ?? [])
                                            .map((m) => MediaItem.fromJson(Map<String, dynamic>.from(m as Map)))
                                            .toList(),
                                        createdAt:
                                            DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
                                        author: MiniUser(
                                          id: map['author_id'] as String? ?? '',
                                          username: map['username'] as String? ?? '',
                                          fullName: map['full_name'] as String? ?? '',
                                          avatarUrl: map['avatar_url'] as String?,
                                        ),
                                        likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
                                        commentCount: (map['comment_count'] as num?)?.toInt() ?? 0,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Text(map['body'] as String? ?? '', style: const TextStyle(fontSize: 13.5, height: 1.4)),
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 30),
                  ],
                ),
    );
  }

  Future<void> _compose(BuildContext context) async {
    final controller = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                maxLines: 4,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Share with the community…'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (controller.text.trim().isEmpty) return;
                  await context
                      .read<AppState>()
                      .createCommunityPost(data!['community']['id'] as String, controller.text.trim());
                  if (context.mounted) Navigator.pop(context, true);
                },
                child: const Text('Publish'),
              ),
            ],
          ),
        ),
      ),
    );
    if (sent == true) await _load();
  }
}
