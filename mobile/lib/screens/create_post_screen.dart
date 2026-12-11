import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class CreatePostScreen extends StatefulWidget {
  final bool storyMode;
  const CreatePostScreen({super.key, this.storyMode = false});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _body = TextEditingController();
  final _location = TextEditingController();
  final _mediaUrl = TextEditingController();
  final List<MediaItem> media = [];
  String visibility = 'public';
  bool storyMode = false;
  bool busy = false;

  static const suggestions = [
    'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1000&q=80',
  ];

  @override
  void initState() {
    super.initState();
    storyMode = widget.storyMode;
  }

  @override
  void dispose() {
    _body.dispose();
    _location.dispose();
    _mediaUrl.dispose();
    super.dispose();
  }

  void _addUrl(String url) {
    if (url.trim().isEmpty) return;
    setState(() {
      media.add(MediaItem(url: url.trim()));
      _mediaUrl.clear();
    });
  }

  Future<void> _submit() async {
    if (storyMode && media.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A story needs an image URL')));
      return;
    }
    if (!storyMode && _body.text.trim().isEmpty && media.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add text or media first')));
      return;
    }
    setState(() => busy = true);
    try {
      if (storyMode) {
        await context.read<AppState>().createStory(media.first.url, caption: _body.text.trim());
      } else {
        await context.read<AppState>().createPost(
              body: _body.text.trim(),
              media: media,
              location: _location.text.trim().isEmpty ? null : _location.text.trim(),
              visibility: visibility,
            );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(storyMode ? 'Story published' : 'Post published')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(storyMode ? 'New story' : 'New post'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton(
              onPressed: busy ? null : _submit,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), minimumSize: const Size(0, 36)),
              child: busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Publish', style: TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (storyMode)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: true,
              onChanged: (_) {},
              title: const Text('Story mode', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: const Text('Stories disappear after 24 hours', style: TextStyle(fontSize: 11.5)),
            ),
          TextField(
            controller: _body,
            maxLines: 5,
            autofocus: !storyMode,
            decoration: InputDecoration(
              hintText: storyMode ? 'Add a caption…' : 'What is happening? Use #hashtags and @mentions',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _mediaUrl,
                  decoration: const InputDecoration(hintText: 'Paste an image URL', prefixIcon: Icon(Icons.link, size: 18)),
                  onSubmitted: _addUrl,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () => _addUrl(_mediaUrl.text),
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
                tooltip: 'Add media',
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (media.isNotEmpty)
            SizedBox(
              height: 96,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: media.length,
                itemBuilder: (context, i) => Stack(
                  children: [
                    Container(
                      width: 96,
                      margin: const EdgeInsets.only(right: 8),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
                      child: CachedNetworkImage(imageUrl: media[i].url, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 12,
                      top: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => media.removeAt(i)),
                        child: const CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.close, size: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          const Text('Quick images', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.length,
              itemBuilder: (context, i) => GestureDetector(
                onTap: () => _addUrl(suggestions[i]),
                child: Container(
                  width: 62,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(image: NetworkImage(suggestions[i]), fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!storyMode) ...[
            TextField(
              controller: _location,
              decoration: const InputDecoration(
                hintText: 'Add location',
                prefixIcon: Icon(Icons.place_outlined, size: 19),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: visibility,
              decoration: const InputDecoration(
                labelText: 'Audience',
                prefixIcon: Icon(Icons.visibility_outlined, size: 19),
              ),
              items: const [
                DropdownMenuItem(value: 'public', child: Text('Everyone')),
                DropdownMenuItem(value: 'followers', child: Text('Followers only')),
                DropdownMenuItem(value: 'private', child: Text('Only me')),
              ],
              onChanged: (v) => setState(() => visibility = v ?? 'public'),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.tips_and_updates_outlined, size: 18, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tag an event with #hashtags, or link a post to an event from the event page.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
