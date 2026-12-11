import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/event_card.dart';
import 'event_details_screen.dart';
import 'my_events_screen.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String kind = '';
  String when = 'upcoming';
  String? category;
  String filter = 'All';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AppState>().loadEvents(when: when));
  }

  void _reload() {
    context.read<AppState>().loadEvents(
          kind: kind.isEmpty ? null : kind,
          when: when,
          category: category,
        );
  }

  void _pickFilter(String value) {
    setState(() {
      filter = value;
      kind = '';
      when = value == 'Today' ? 'today' : value == 'This Week' ? 'week' : 'upcoming';
      if (value == 'Meetups') {
        kind = 'meetup';
        when = 'upcoming';
      }
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final events = state.events;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => _reload(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 8, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Events',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                    ),
                    CircleIconButton(
                      icon: Icons.confirmation_number_outlined,
                      tooltip: 'My events',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEventsScreen())),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FilterPills(
                items: const ['All', 'Today', 'This Week', 'Meetups'],
                selected: filter,
                onSelect: _pickFilter,
              ),
            ),
            if (state.featuredEvents.isNotEmpty && kind.isEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Featured',
                  actionLabel: 'My events',
                  onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEventsScreen())),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 330,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: state.featuredEvents.length,
                    itemBuilder: (context, i) => SizedBox(
                      width: 300,
                      child: EventCard(
                        event: state.featuredEvents[i],
                        onTap: () => _open(context, state.featuredEvents[i].id),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: SectionHeader(
                title: kind == 'meetup' ? 'Meetups near you' : 'Upcoming events',
                actionLabel: 'My events',
                onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyEventsScreen())),
              ),
            ),
            if (events.isEmpty)
              const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'No events here yet',
                  message: 'Try another filter or create your own event.',
                ),
              )
            else
              SliverList.builder(
                itemCount: events.length,
                itemBuilder: (context, i) => EventCard(
                  event: events[i],
                  onTap: () => _open(context, events[i].id),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, String id) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: id)))
        .then((_) => _reload());
  }
}
