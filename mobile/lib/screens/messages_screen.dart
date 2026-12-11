import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _search = TextEditingController();
  String query = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AppState>().loadConversations());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final conversations = state.conversations
        .where((c) => query.isEmpty || c.displayName.toLowerCase().contains(query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'New message',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Start a chat from the Connect tab.')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Start a chat from the Connect tab.')),
          );
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.edit_outlined, size: 22),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 6),
            child: AppSearchField(
              hint: 'Search chats...',
              controller: _search,
              onSubmitted: (v) => setState(() => query = v.trim()),
            ),
          ),
          Expanded(
            child: conversations.isEmpty
                ? const EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'No conversations yet',
                    message: 'Message someone from their profile or from Connect.',
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => state.loadConversations(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 88),
                      itemCount: conversations.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                      itemBuilder: (context, i) {
                        final c = conversations[i];
                        final other = c.otherMember;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: Avatar(
                            url: other?.avatarUrl,
                            name: c.displayName,
                            size: 48,
                            ring: c.unread > 0,
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(c.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontWeight: c.unread > 0 ? FontWeight.w800 : FontWeight.w600, fontSize: 14.5)),
                              ),
                              if (c.lastAt != null)
                                Text(timeAgo(c.lastAt!),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                          subtitle: Text(
                            c.lastMessage.isEmpty ? 'Say hello 👋' : c.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.unread > 0 ? AppColors.textPrimary : AppColors.textSecondary,
                              fontWeight: c.unread > 0 ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          trailing: c.unread > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration:
                                      BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                                  child: Text('${c.unread}',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                                )
                              : null,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id, title: c.displayName)),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
