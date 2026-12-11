import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/post_card.dart';
import '../widgets/common.dart';
import 'user_profile_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final Post post;
  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _comment = TextEditingController();
  List<CommentItem> comments = [];
  bool loading = true;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<AppState>().loadComments(widget.post.id);
      if (mounted) setState(() => comments = data);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _send() async {
    final text = _comment.text.trim();
    if (text.isEmpty) return;
    setState(() => sending = true);
    try {
      final comment = await context.read<AppState>().addComment(widget.post.id, text);
      _comment.clear();
      setState(() => comments = [...comments, comment]);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final post = state.feed.firstWhere((p) => p.id == widget.post.id, orElse: () => widget.post);

    return Scaffold(
      appBar: AppBar(title: const Text('Post')),
      body: ListView(
        children: [
          PostCard(
            post: post,
            showActions: true,
            onLike: () => state.toggleLike(post),
            onBookmark: () => state.toggleBookmark(post),
            onOpenProfile: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => UserProfileScreen(username: post.author.username)),
            ),
          ),
          const SectionHeader(title: 'Comments'),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else if (comments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.chat_bubble_outline,
                title: 'No comments yet',
                message: 'Start the conversation.',
              ),
            )
          else
            ...comments.map((c) => Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Avatar(url: c.author.avatarUrl, name: c.author.fullName, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.author.fullName,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              const SizedBox(height: 2),
                              Text(c.body, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Avatar(url: state.me?.avatarUrl, name: state.me?.fullName ?? 'You', size: 34),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _comment,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: 'Write a comment…',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: sending ? null : _send,
                icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                tooltip: 'Send comment',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
