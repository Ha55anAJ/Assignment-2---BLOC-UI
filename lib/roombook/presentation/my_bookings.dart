import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../domain/booking.dart';
import 'providers.dart';

class MyBookings extends ConsumerWidget {
  const MyBookings({super.key, required this.student, required this.now});

  final Student student;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final interval = slotLength.inMilliseconds;
    final cutoff = DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch ~/ interval * interval,
      isUtc: true,
    );
    final provider = upcomingProvider((uid: student.uid, now: cutoff));
    final rooms = ref.watch(roomsProvider).asData?.value ?? [];
    final names = {for (final room in rooms) room.id: room.name};
    final busy = ref.watch(bookingActionProvider).isLoading;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('Upcoming', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            ...ref
                .watch(provider)
                .when(
                  loading: () => [const LinearProgressIndicator()],
                  error: (_, _) => [
                    TextButton(
                      onPressed: () => ref.invalidate(provider),
                      child: const Text('Could not load bookings. Retry'),
                    ),
                  ],
                  data: (items) {
                    final active = items.where(
                      (item) => item.statusAt(now) == 'active',
                    );
                    final cancelled = items.where(
                      (item) => item.status == 'cancelled',
                    );
                    return [
                      if (active.isEmpty)
                        const Text('You have no upcoming bookings.'),
                      for (final booking in active)
                        _BookingTile(
                          booking: booking,
                          name: names[booking.roomId],
                          now: now,
                          onCancel:
                              busy || !booking.canCancelAt(now, asAdmin: false)
                              ? null
                              : () => _cancel(context, ref, booking),
                        ),
                      if (cancelled.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Cancelled',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        for (final booking in cancelled)
                          _BookingTile(
                            booking: booking,
                            name: names[booking.roomId],
                            now: now,
                          ),
                      ],
                    ];
                  },
                ),
            const SizedBox(height: 24),
            Text(
              'Past bookings',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            _History(
              key: ValueKey((student.uid, cutoff)),
              uid: student.uid,
              cutoff: cutoff,
              names: names,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: const Text(
          'The slot will become available to other students.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref
          .read(bookingActionProvider.notifier)
          .cancel(student, booking.id);
    }
  }
}

class _History extends ConsumerStatefulWidget {
  const _History({
    super.key,
    required this.uid,
    required this.cutoff,
    required this.names,
  });

  final String uid;
  final DateTime cutoff;
  final Map<String, String> names;

  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  final _bookings = <Booking>[];
  Object? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await ref
          .read(repositoryProvider)
          .history(widget.uid, widget.cutoff, cursor: _cursor);
      if (!mounted) return;
      setState(() {
        _bookings.addAll(page.bookings);
        _cursor = page.cursor;
        _hasMore = page.hasMore;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final booking in _bookings)
        _BookingTile(
          booking: booking,
          name: widget.names[booking.roomId],
          now: widget.cutoff,
        ),
      if (_loading)
        const LinearProgressIndicator()
      else if (_failed)
        TextButton(
          onPressed: _load,
          child: const Text('Could not load history. Retry'),
        )
      else if (_hasMore)
        OutlinedButton(onPressed: _load, child: const Text('Load more'))
      else if (_bookings.isEmpty)
        const Text('No past bookings yet.'),
    ],
  );
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({
    required this.booking,
    this.name,
    required this.now,
    this.onCancel,
  });

  final Booking booking;
  final String? name;
  final DateTime now;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final start = DateFormat('EEE d MMM, h:mm a')
        .format(campusTime(booking.start));
    final end = DateFormat('h:mm a').format(campusTime(booking.end));
    final status = booking.statusAt(now);
    final displayStatus = '${status[0].toUpperCase()}${status.substring(1)}';
    return Card(
      child: ListTile(
        title: Text(name ?? booking.roomId),
        subtitle: Text('$start – $end\n$displayStatus'),
        isThreeLine: true,
        trailing: onCancel == null
            ? null
            : TextButton(onPressed: onCancel, child: const Text('Cancel')),
      ),
    );
  }
}
