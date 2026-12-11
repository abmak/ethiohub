import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String filter = 'All';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AppState>().loadNotifications());
  }

  IconData _icon(String type) => switch (type) {
        'like' => Icons.favorite,
        'comment' => Icons.chat_bubble,
        'follow' => Icons.person_add,
        'connection_request' || 'connection_accepted' => Icons.handshake_outlined,
        'event_registration' || 'event_approved' => Icons.event_available,
        'event_cancelled' => Icons.event_busy,
        'announcement' || 'event_new' => Icons.campaign_outlined,
        'community_join' || 'community_announcement' => Icons.groups_2_outlined,
        'share' => Icons.share,
        'verification' => Icons.verified,
        _ => Icons.notifications,
      };

  Color _color(String type) => switch (type) {
        'like' || 'event_cancelled' => AppColors.coral,
        'follow' || 'connection_request' || 'connection_accepted' => AppColors.accent,
        _ => AppColors.primary,
      };

  bool _matches(String type) => switch (filter) {
        'Likes' => type == 'like',
        'Comments' => type == 'comment',
        'Events' => type.startsWith('event') || type == 'announcement',
        'Follows' => type == 'follow' || type.startsWith('connection'),
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.notifications.where((n) => _matches(n.type)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: state.notifications.isEmpty ? null : () => state.markAllNotificationsRead(),
            child: const Text('Mark all read', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
      body: Column(
        children: [
          FilterPills(
            items: const ['All', 'Likes', 'Comments', 'Events', 'Follows'],
            selected: filter,
            onSelect: (value) => setState(() => filter = value),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.notifications_none,
                    title: 'No notifications',
                    message: 'Likes, comments, invites and reminders appear here.',
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => state.loadNotifications(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 4, bottom: 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 74),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          tileColor: n.isRead ? null : AppColors.primary.withValues(alpha: 0.04),
                          leading: Stack(
                            children: [
                              Avatar(url: n.actorAvatar, name: n.actorName ?? 'EthioHub', size: 44),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: Icon(_icon(n.type), size: 12, color: _color(n.type)),
                                ),
                              ),
                            ],
                          ),
                          title: Text(n.body,
                              style: TextStyle(
                                  fontSize: 13.5, fontWeight: n.isRead ? FontWeight.normal : FontWeight.w600)),
                          subtitle: Text(timeAgo(n.createdAt),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          trailing: n.isRead
                              ? null
                              : Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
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
