import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/osm_map.dart';
import '../widgets/remote_image.dart';
import 'chat_screen.dart';
import 'navigation_screen.dart';
import 'user_profile_screen.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;
  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await context.read<AppState>().loadEventDetail(widget.eventId);
      if (!mounted) return;
      setState(() {
        data = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  EventItem get event => EventItem.fromJson(Map<String, dynamic>.from(data!['event'] as Map));

  Future<void> _register(String status) async {
    setState(() => busy = true);
    try {
      final registration = await context.read<AppState>().registerForEvent(widget.eventId, status: status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(switch (registration['status']) {
          'attending' => 'You are going. Your QR ticket is ready.',
          'pending' => 'Request sent. The organizer will review it.',
          'waitlisted' => 'Event is full. You are on the waiting list.',
          _ => 'Saved as interested.',
        }),
      ));
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }
    if (error != null || data == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event')),
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Cannot load this event',
          message: error ?? 'Try again later.',
          actionLabel: 'Retry',
          onAction: _load,
        ),
      );
    }

    final e = event;
    final attendees = (data!['attendees'] as List? ?? []).cast<Map<String, dynamic>>();
    final reviews = (data!['reviews'] as List? ?? []).cast<Map<String, dynamic>>();
    final ticketTypes = (data!['ticketTypes'] as List? ?? []).cast<Map<String, dynamic>>();
    final announcements = (data!['announcements'] as List? ?? []).cast<Map<String, dynamic>>();
    final conversationId = data!['conversationId'] as String?;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withValues(alpha: 0.35),
                  child: IconButton(
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                    onPressed: () => ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Event link copied'))),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  RemoteImage(
                    url: e.coverUrl,
                    fallback: AppImages.forCategory(e.category, seed: e.title),
                    showErrorHint: true,
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0.15), Colors.black.withValues(alpha: 0.55)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TagPill(
                        text: e.kind == 'meetup' ? 'MEETUP' : e.category.toUpperCase(),
                        icon: e.kind == 'meetup' ? Icons.groups_2_outlined : Icons.local_activity_outlined,
                      ),
                      const SizedBox(width: 8),
                      TagPill(
                        text: money(e.price, currency: e.currency),
                        color: e.isPaid ? AppColors.coral : AppColors.success,
                        icon: e.isPaid ? Icons.confirmation_number_outlined : Icons.lock_open,
                      ),
                      const Spacer(),
                      if (e.rating != null)
                        Row(children: [
                          const Icon(Icons.star_rounded, color: AppColors.warning, size: 18),
                          Text(' ${e.rating} (${e.reviewCount})',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(e.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.2)),
                  const SizedBox(height: 14),
                  _infoRow(Icons.calendar_today_outlined, fullDate(e.startsAt), '${clockTime(e.startsAt)} start'),
                  _infoRow(Icons.place_outlined, e.venueName ?? e.city ?? 'Location to be announced',
                      [e.address, e.city].whereType<String>().join(', ')),
                  _infoRow(Icons.people_outline, '${e.attendeeCount} attending',
                      e.capacity != null ? '${e.compactCapacity} places' : 'Open capacity'),
                  const SizedBox(height: 16),
                  if (e.organizer != null)
                    SoftCard(
                      padding: const EdgeInsets.all(12),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => UserProfileScreen(username: e.organizer!.username)),
                      ),
                      child: Row(
                        children: [
                          Avatar(url: e.organizer!.avatarUrl, name: e.organizer!.fullName, size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Flexible(
                                    child: Text(e.organizer!.fullName,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                  ),
                                  if (e.organizer!.isVerified) ...[
                                    const SizedBox(width: 4),
                                    const VerifiedBadge(size: 14),
                                  ],
                                ]),
                                Text('Organizer · @${e.organizer!.username}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  if (e.lat != null && e.lng != null) ...[
                    const SizedBox(height: 16),
                    _EventMap(event: e),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: _statusSection(e)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 18, AppSpacing.lg, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('About this event', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(e.description.isEmpty ? 'Organizer has not added a description yet.' : e.description,
                      style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textPrimary)),
                ],
              ),
            ),
          ),
          if (ticketTypes.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'Tickets')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: ticketTypes
                      .map((t) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.confirmation_number_outlined, color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(child: Text(t['name'] as String? ?? 'Ticket',
                                    style: const TextStyle(fontWeight: FontWeight.w600))),
                                Text(money((t['price'] as num?)?.toDouble() ?? 0, currency: e.currency),
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
          if (announcements.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'Organizer announcements')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: announcements
                      .map((a) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(a['body'] as String? ?? ''),
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
          if (conversationId != null) ...[
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(conversationId: conversationId, title: '${e.title} chat'),
                    ),
                  ),
                  icon: const Icon(Icons.forum_outlined, size: 18),
                  label: const Text('Open event discussion'),
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SectionHeader(title: 'Who is coming')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 84,
              child: attendees.isEmpty
                  ? const Center(
                      child: Text('Be the first to join', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      itemCount: attendees.length,
                      itemBuilder: (context, i) {
                        final a = MiniUser.fromJson(attendees[i]);
                        return Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: GestureDetector(
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => UserProfileScreen(username: a.username))),
                            child: Column(
                              children: [
                                Avatar(url: a.avatarUrl, name: a.fullName, size: 50),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 56,
                                  child: Text(a.username,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          if (reviews.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'Reviews')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: reviews
                      .map((r) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                                    Text(' ${r['rating']}',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                    const SizedBox(width: 8),
                                    Text(r['author']?['fullName'] as String? ?? 'Attendee',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    if (r['isVerified'] == true) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.verified, size: 13, color: AppColors.success),
                                    ],
                                  ],
                                ),
                                if ((r['body'] as String? ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(r['body'] as String),
                                ],
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to events'),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _register('interested'),
                  icon: Icon(e.myStatus == 'interested' ? Icons.star : Icons.star_border, size: 18),
                  label: Text(e.myStatus == 'interested' ? 'Interested' : 'Interested'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _register('attending'),
                  icon: Icon(e.myStatus == 'attending' ? Icons.check_circle : Icons.local_activity_outlined, size: 18),
                  label: Text(
                    switch (e.myStatus) {
                      'attending' => 'You are going',
                      'pending' => 'Request pending',
                      'waitlisted' => 'On waiting list',
                      _ => e.requiresApproval ? 'Request to join' : 'Join event',
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusSection(EventItem e) {
    if (e.ticketCode == null) return const SizedBox(height: 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 16, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF5B4BFF), Color(0xFF8A6BFF)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: QrImageView(data: e.ticketCode!, size: 86, backgroundColor: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your digital ticket',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(e.ticketCode!, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  const Text('Show this code at the entrance.',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => _cancel(e),
                    child: const Text('Cancel participation',
                        style: TextStyle(color: Colors.white, fontSize: 11.5, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancel(EventItem e) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel participation?'),
        content: const Text('Your ticket will be released to the waiting list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep ticket')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AppState>().cancelRegistration(e.id);
    await _load();
  }

  Widget _infoRow(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension on EventItem {
  String get compactCapacity => capacity == null ? '' : '${capacity! - attendeeCount}';
}

class _EventMap extends StatelessWidget {
  final EventItem event;
  const _EventMap({required this.event});

  @override
  Widget build(BuildContext context) {
    final point = LatLng(event.lat!, event.lng!);
    final place = [event.venueName, event.city].whereType<String>().where((s) => s.isNotEmpty).join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Location', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: SizedBox(
              height: 170,
              child: OsmMap(
                center: point,
                zoom: 15,
                interactive: false,
                markers: [placePin(point)],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NavigationScreen(
                  title: event.title,
                  subtitle: place,
                  destination: point,
                ),
              ),
            ),
            icon: const Icon(Icons.navigation_outlined, size: 18),
            label: const Text('Navigate to this event'),
          ),
        ),
      ],
    );
  }
}
