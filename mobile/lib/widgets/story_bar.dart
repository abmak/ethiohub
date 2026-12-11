import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'avatar.dart';

class StoryBar extends StatelessWidget {
  final List<StoryGroup> stories;
  final UserProfileLite? me;
  final ValueChanged<StoryGroup> onOpen;
  final VoidCallback? onAddStory;

  const StoryBar({super.key, required this.stories, this.me, required this.onOpen, this.onAddStory});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          _StoryTile(
            label: 'Your Story',
            avatarUrl: me?.avatarUrl,
            name: me?.name ?? 'You',
            isMine: true,
            onTap: onAddStory,
          ),
          ...stories.map((group) => _StoryTile(
                label: group.username,
                avatarUrl: group.avatarUrl,
                name: group.username,
                seen: group.seen,
                onTap: () => onOpen(group),
              )),
        ],
      ),
    );
  }
}

class UserProfileLite {
  final String? avatarUrl;
  final String name;
  const UserProfileLite({this.avatarUrl, required this.name});
}

class _StoryTile extends StatelessWidget {
  final String label;
  final String? avatarUrl;
  final String name;
  final bool seen;
  final bool isMine;
  final VoidCallback? onTap;

  const _StoryTile({
    required this.label,
    this.avatarUrl,
    required this.name,
    this.seen = false,
    this.isMine = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            const SizedBox(height: 4),
            Stack(
              children: [
                Avatar(
                  url: avatarUrl,
                  name: name,
                  size: 62,
                  ring: true,
                  ringColor: seen ? AppColors.border : AppColors.primary,
                ),
                if (isMine)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.add, size: 12, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StoryViewer extends StatefulWidget {
  final StoryGroup group;
  const StoryViewer({super.key, required this.group});

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final story = widget.group.stories[index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: story.mediaUrl,
              fit: BoxFit.contain,
              errorWidget: (_, __, ___) => const Center(
                child: Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 48),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: List.generate(
                        widget.group.stories.length,
                        (i) => Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: i <= index ? Colors.white : Colors.white38,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Avatar(url: widget.group.avatarUrl, name: widget.group.username, size: 34),
                        const SizedBox(width: 8),
                        Text('@${widget.group.username}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: () {
                if (index < widget.group.stories.length - 1) {
                  setState(() => index += 1);
                } else {
                  Navigator.pop(context);
                }
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                  ),
                ),
                child: Text(
                  story.caption.isEmpty ? 'Tap to continue' : story.caption,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
