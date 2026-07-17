import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import '../providers/service_provider.dart';
import '../../data/service_repository.dart';

class BookServiceScreen extends ConsumerStatefulWidget {
  final String listingId;
  const BookServiceScreen({super.key, required this.listingId});

  @override
  ConsumerState<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends ConsumerState<BookServiceScreen> {
  DateTime? _date;
  TimeOfDay? _time;
  final _notesCtrl = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit(String customerId) async {
    if (_date == null || _time == null) {
      setState(() => _error = 'Please choose a date and time.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final listing = await ref.read(serviceListingDetailProvider(widget.listingId).future);
      if (listing == null) throw Exception('Listing no longer available');

      final dateStr = '${_date!.year.toString().padLeft(4, '0')}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}';
      final timeStr = '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}:00';

      await ref.read(serviceRepositoryProvider).createBooking({
        'listing_id': listing.id,
        'provider_id': listing.providerId,
        'customer_id': customerId,
        'scheduled_date': dateStr,
        'scheduled_time': timeStr,
        'price': listing.price,
        'currency': listing.currency,
        'customer_notes': _notesCtrl.text.trim(),
      });

      ref.invalidate(myBookingsAsCustomerProvider(customerId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking request sent! The provider will confirm shortly.'), backgroundColor: Colors.green),
      );
      context.go('/services/my-bookings');
    } catch (e) {
      setState(() => _error = 'Failed to book: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in first.')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Book Service')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(_date == null ? 'Choose Date' : '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}'),
              onPressed: _pickDate,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.access_time, size: 18),
              label: Text(_time == null ? 'Choose Time' : _time!.format(context)),
              onPressed: _pickTime,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 4,
              decoration: InputDecoration(labelText: 'Notes for the provider (optional)', hintText: 'e.g. Gate code, specific issue details...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            LoadingButton(isLoading: _isSubmitting, onPressed: () => _submit(user.uid), label: 'Confirm Booking'),
          ],
        ),
      ),
    );
  }
}
