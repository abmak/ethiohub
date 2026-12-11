import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/avatar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _location;
  late final TextEditingController _profession;
  late final TextEditingController _interests;
  late final TextEditingController _avatar;
  late final TextEditingController _cover;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final me = context.read<AppState>().me;
    _name = TextEditingController(text: me?.fullName ?? '');
    _bio = TextEditingController(text: me?.bio ?? '');
    _location = TextEditingController(text: me?.location ?? '');
    _profession = TextEditingController(text: me?.profession ?? '');
    _interests = TextEditingController(text: me?.interests.join(', ') ?? '');
    _avatar = TextEditingController(text: me?.avatarUrl ?? '');
    _cover = TextEditingController(text: me?.coverUrl ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _location.dispose();
    _profession.dispose();
    _interests.dispose();
    _avatar.dispose();
    _cover.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      await context.read<AppState>().updateProfile({
        'fullName': _name.text.trim(),
        'bio': _bio.text.trim(),
        'location': _location.text.trim(),
        'profession': _profession.text.trim(),
        'interests': _interests.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        'avatarUrl': _avatar.text.trim(),
        'coverUrl': _cover.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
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
    final me = context.watch<AppState>().me;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: busy ? null : _save,
            child: busy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(child: Avatar(url: _avatar.text, name: me?.fullName ?? 'You', size: 88, ring: true)),
          const SizedBox(height: 8),
          Center(
            child: Text('@${me?.username ?? ''}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 20),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
          const SizedBox(height: 12),
          TextField(controller: _bio, maxLines: 3, decoration: const InputDecoration(labelText: 'Bio', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          TextField(controller: _profession, decoration: const InputDecoration(labelText: 'Profession')),
          const SizedBox(height: 12),
          TextField(controller: _location, decoration: const InputDecoration(labelText: 'Location')),
          const SizedBox(height: 12),
          TextField(
            controller: _interests,
            decoration: const InputDecoration(
              labelText: 'Interests',
              hintText: 'coffee, technology, hiking',
              helperText: 'Separate interests with commas',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _avatar,
            decoration: const InputDecoration(labelText: 'Profile photo URL'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cover,
            decoration: const InputDecoration(labelText: 'Cover photo URL'),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Photos are added by URL in this demo. In production, uploads go to the media service from the same screen.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: busy ? null : _save, child: const Text('Save changes')),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
