import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'avatar.dart';
import 'common.dart';
import 'remote_image.dart';

class EventCard extends StatelessWidget {
  final EventItem event;
  final VoidCallback? onTap;
  final bool compact;

  const EventCard({super.key, required this.event, this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final status = event.myStatus;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  SizedBox(
                    height: compact ? 140 : 168,
                    width: double.infinity,
                    child: RemoteImage(
                      url: event.coverUrl,
                      fallback: AppImages.forCategory(event.category, seed: event.title),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        event.kind == 'meetup' ? 'Meetup' : event.category.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                      ),
                    ),
                  ),
                  if (event.isPaid)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          money(event.price, currency: event.currency),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: -0.2),
                        ),
                      ),
                      if (event.rating != null) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.star_rounded, size: 16, color: AppColors.warning),
                        const SizedBox(width: 2),
                        Text('${event.rating}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 7),
                  _InfoRow(icon: Icons.calendar_today_outlined, text: '${shortDate(event.startsAt)} · ${clockTime(event.startsAt)}'),
                  const SizedBox(height: 4),
                  _InfoRow(
                    icon: Icons.place_outlined,
                    text: [event.venueName, event.city].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Avatar(
                        url: event.organizer?.avatarUrl,
                        name: event.organizer?.fullName ?? 'Organizer',
                        size: 22,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          event.organizer?.fullName ?? 'Organizer',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ),
                      const Icon(Icons.people_outline, size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(compactCount(event.attendeeCount),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: PillButton(
                      label: status == 'attending'
                          ? 'Going'
                          : status == 'pending'
                              ? 'Pending approval'
                              : status == 'interested'
                                  ? 'Interested'
                                  : 'Interested',
                      icon: status == 'attending' ? Icons.check_circle_outline : Icons.star_border_rounded,
                      filled: status == 'attending',
                      expanded: true,
                      onTap: onTap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class EventMiniTile extends StatelessWidget {
  final EventItem event;
  final VoidCallback? onTap;
  const EventMiniTile({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 62,
              height: 62,
              child: RemoteImage(
                url: event.coverUrl,
                fallback: AppImages.forCategory(event.category, seed: event.title),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 4),
                Text('${shortDate(event.startsAt)} · ${clockTime(event.startsAt)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(event.venueName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
