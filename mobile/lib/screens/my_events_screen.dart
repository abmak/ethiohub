import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/event_card.dart';
import 'event_details_screen.dart';

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({super.key});

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AppState>().loadMyEvents());
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.myEvents;
    final attending = all.where((e) => e.myStatus == 'attending').toList();
    final interested = all.where((e) => e.myStatus == 'interested' || e.myStatus == 'pending').toList();
    final past = all.where((e) => e.startsAt.isBefore(DateTime.now())).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My events'),
        bottom: TabBar(
          controller: tabs,
          isScrollable: true,
          labelColor: AppColors.primary,
          indicatorColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Tickets'),
            Tab(text: 'Interested'),
            Tab(text: 'Past'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabs,
        children: [
          _list(attending, 'No tickets yet', 'Join an event to get your QR ticket.'),
          _list(interested, 'No interested events', 'Mark events you like with the star button.'),
          _list(past, 'No past events', 'Events you attended appear here.'),
          _list(all, 'No events yet', 'Discover events on the Events tab.'),
        ],
      ),
    );
  }

  Widget _list(List<EventItem> items, String title, String message) {
    if (items.isEmpty) {
      return EmptyState(icon: Icons.event_note_outlined, title: title, message: message);
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<AppState>().loadMyEvents(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 16),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final event = items[i];
          return Column(
            children: [
              EventCard(
                event: event,
                compact: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)),
                ),
              ),
              if (event.ticketCode != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 14),
                  child: InkWell(
                    onTap: () => _showTicket(event),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          QrImageView(data: event.ticketCode!, size: 54, backgroundColor: Colors.white),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Digital ticket',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                Text(event.ticketCode!,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Icon(Icons.open_in_full, size: 18, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showTicket(EventItem event) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 42, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Text(event.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text('${fullDate(event.startsAt)} · ${clockTime(event.startsAt)}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(data: event.ticketCode ?? event.id, size: 200, backgroundColor: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(event.ticketCode ?? '', style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Text(event.venueName ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
