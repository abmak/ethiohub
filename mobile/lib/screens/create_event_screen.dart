import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../core/geo.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'map_picker_screen.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController(text: 'Addis Ababa');
  final _capacity = TextEditingController();
  final _price = TextEditingController();

  String kind = 'event';
  String category = 'social';
  bool requiresApproval = false;
  bool isPaid = false;
  bool busy = false;
  DateTime startsAt = DateTime.now().add(const Duration(days: 7));
  TimeOfDay startTime = const TimeOfDay(hour: 18, minute: 0);
  LatLng? location;

  static const categories = ['music', 'technology', 'business', 'sports', 'photography', 'food', 'travel', 'social'];

  static const covers = [
    'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1000&q=80',
    'https://images.unsplash.com/photo-1493711662062-fa541adb3fc8?auto=format&fit=crop&w=1000&q=80',
  ];
  String cover = covers.first;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _address.dispose();
    _city.dispose();
    _capacity.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startsAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => startsAt = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: startTime);
    if (picked != null) setState(() => startTime = picked);
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(initial: location ?? Geo.addisAbaba, venue: _venue.text.trim()),
      ),
    );
    if (picked != null) setState(() => location = picked);
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a title')));
      return;
    }
    setState(() => busy = true);
    final start = DateTime(startsAt.year, startsAt.month, startsAt.day, startTime.hour, startTime.minute);
    try {
      await context.read<AppState>().createEvent({
        'kind': kind,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'coverUrl': cover,
        'category': category,
        'startsAt': start.toUtc().toIso8601String(),
        'venueName': _venue.text.trim(),
        'address': _address.text.trim(),
        'city': _city.text.trim(),
        'lat': location?.latitude,
        'lng': location?.longitude,
        'capacity': _capacity.text.trim().isEmpty ? null : int.tryParse(_capacity.text.trim()),
        'isPaid': isPaid,
        'price': isPaid ? double.tryParse(_price.text.trim()) ?? 0 : 0,
        'requiresApproval': requiresApproval,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Published successfully')));
        Navigator.pop(context, true);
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
      appBar: AppBar(title: Text(kind == 'meetup' ? 'Create meetup' : 'Create event')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'event', label: Text('Event'), icon: Icon(Icons.local_activity_outlined, size: 16)),
              ButtonSegment(value: 'meetup', label: Text('Meetup'), icon: Icon(Icons.groups_2_outlined, size: 16)),
            ],
            selected: {kind},
            onSelectionChanged: (v) => setState(() => kind = v.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Title', hintText: 'Sunset acoustic night'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'What happens, who should come, what to bring…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c[0].toUpperCase() + c.substring(1))))
                .toList(),
            onChanged: (v) => setState(() => category = v ?? category),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text('${startsAt.day}/${startsAt.month}/${startsAt.year}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 17),
                  label: Text(startTime.format(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(controller: _venue, decoration: const InputDecoration(labelText: 'Venue name')),
          const SizedBox(height: 12),
          TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
          const SizedBox(height: 12),
          TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickLocation,
            icon: const Icon(Icons.map_outlined, size: 18),
            label: Text(location == null ? 'Pick location on map' : 'Change location on map'),
          ),
          if (location != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Pin: ${location!.latitude.toStringAsFixed(5)}, ${location!.longitude.toStringAsFixed(5)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _capacity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Capacity', hintText: 'e.g. 50'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _price,
                  enabled: isPaid,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (ETB)',
                    hintText: isPaid ? 'e.g. 500' : 'Free',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: isPaid,
            onChanged: (v) => setState(() => isPaid = v),
            title: const Text('Paid event', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: const Text('Tickets need payment confirmation', style: TextStyle(fontSize: 11.5)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: requiresApproval,
            onChanged: (v) => setState(() => requiresApproval = v),
            title: const Text('Approve each participant', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: const Text('You review requests before they become tickets', style: TextStyle(fontSize: 11.5)),
          ),
          const SizedBox(height: 14),
          const Text('Cover image', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 8),
          SizedBox(
            height: 74,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: covers.length,
              itemBuilder: (context, i) => GestureDetector(
                onTap: () => setState(() => cover = covers[i]),
                child: Container(
                  width: 110,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cover == covers[i] ? AppColors.primary : Colors.transparent,
                      width: 2.5,
                    ),
                    image: DecorationImage(image: NetworkImage(covers[i]), fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : _submit,
            child: busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(kind == 'meetup' ? 'Publish meetup' : 'Publish event'),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
