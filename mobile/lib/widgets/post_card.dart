import 'package:flutter/material.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'avatar.dart';
import 'common.dart';
import 'remote_image.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onLike;
  final VoidCallback? onBookmark;
  final VoidCallback? onComment;
  final VoidCallback? onShare;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenPost;
  final VoidCallback? onMore;
  final bool showActions;

  const PostCard({
    super.key,
    required this.post,
    this.onLike,
    this.onBookmark,
    this.onComment,
    this.onShare,
    this.onOpenProfile,
    this.onOpenPost,
    this.onMore,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpenPost,
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 12),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onOpenProfile,
                  child: Avatar(url: post.author.avatarUrl, name: post.author.fullName, size: 42),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.author.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                          ),
                          if (post.author.isVerified) ...[const SizedBox(width: 4), const VerifiedBadge(size: 14)],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          timeAgo(post.createdAt),
                          if (post.location != null && post.location!.isNotEmpty) post.location!,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onMore,
                  icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary, size: 20),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'More options',
                ),
              ],
            ),
            if (post.body.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
                child: Text(post.body, style: const TextStyle(fontSize: 14, height: 1.45)),
              ),
            if (post.media.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _MediaGallery(media: post.media),
              ),
            if (post.eventTitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TagPill(text: post.eventTitle!, icon: Icons.local_activity_outlined),
              ),
            if (showActions)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
                child: Row(
                  children: [
                    _ActionIcon(
                      icon: post.liked ? Icons.favorite : Icons.favorite_border,
                      color: post.liked ? AppColors.coral : AppColors.textPrimary,
                      label: compactCount(post.likeCount),
                      onTap: onLike,
                    ),
                    _ActionIcon(
                      icon: Icons.chat_bubble_outline,
                      label: compactCount(post.commentCount),
                      onTap: onComment,
                    ),
                    _ActionIcon(icon: Icons.send_outlined, label: 'Share', onTap: onShare),
                    const Spacer(),
                    _ActionIcon(
                      icon: post.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: post.bookmarked ? AppColors.primary : AppColors.textPrimary,
                      onTap: onBookmark,
                    ),
                  ],
                ),
              ),
            if (post.hashtags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: post.hashtags
                      .take(3)
                      .map((t) => Text('#$t',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w500)))
                      .toList(),
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

class _MediaGallery extends StatelessWidget {
  final List<MediaItem> media;
  const _MediaGallery({required this.media});

  @override
  Widget build(BuildContext context) {
    if (media.length == 1) {
      return AspectRatio(
        aspectRatio: 4 / 3,
        child: RemoteImage(
          url: media.first.url,
          fallback: AppImages.pick(media.first.url),
          showErrorHint: true,
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: RemoteImage(
              url: media[0].url,
              fallback: AppImages.pick(media[0].url),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RemoteImage(
                  url: media[1].url,
                  fallback: AppImages.pick(media[1].url),
                ),
                if (media.length > 2)
                  Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    alignment: Alignment.center,
                    child: Text('+${media.length - 2}',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color? color;
  final VoidCallback? onTap;
  const _ActionIcon({required this.icon, this.label, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? AppColors.textPrimary),
            if (label != null) ...[
              const SizedBox(width: 5),
              Text(label!,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            ],
          ],
        ),
      ),
    );
  }
}
