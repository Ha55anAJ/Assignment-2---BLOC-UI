import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../domain/booking.dart';
import 'my_bookings.dart';
import 'providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.student});

  final Student student;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    final busy = ref.watch(bookingActionProvider).isLoading;
    final now = ref.watch(clockProvider).asData?.value ?? DateTime.now();
    final today = libraryDay(now);
    final lastDay = today.add(const Duration(days: 6));
    final day = _selected;
    final selected = day == null || day.isBefore(today) || day.isAfter(lastDay)
        ? today
        : day;
    final tab = !student.isAdmin && _tab == 2 ? 0 : _tab;

    // Riverpod reports the action result here, where we have a BuildContext.
    ref.listen(bookingActionProvider, (previous, next) {
      if (previous?.isLoading != true || next.isLoading) return;
      final error = next.error;
      final message = error == null
          ? 'Booking updated.'
          : error is BookingException
          ? error.message
          : 'Could not update this booking. Check your connection and try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('IBA RoomBook'),
        bottom: busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: busy ? null : ref.read(sessionProvider).signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: tab == 1
            ? MyBookings(student: student, now: now)
            : _RoomGrid(
                student: student,
                day: selected,
                today: today,
                now: now,
                asAdmin: tab == 2,
                selectDay: (value) => setState(() => _selected = value),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.grid_view),
            label: 'Rooms',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            label: 'My bookings',
          ),
          if (student.isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              label: 'Admin',
            ),
        ],
      ),
    );
  }
}

class _RoomGrid extends ConsumerWidget {
  const _RoomGrid({
    required this.student,
    required this.day,
    required this.today,
    required this.now,
    required this.asAdmin,
    required this.selectDay,
  });

  final Student student;
  final DateTime day;
  final DateTime today;
  final DateTime now;
  final bool asAdmin;
  final ValueChanged<DateTime> selectDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(roomsProvider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              asAdmin ? 'Manage bookings' : 'Study rooms',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              asAdmin ? 'Select a booked slot to view or cancel it.' : 'Select a free slot to book 30 minutes. Times are in Karachi.',
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: List.generate(7, (index) {
                  final date = today.add(Duration(days: index));
                  return ChoiceChip(
                    label: Text(
                      index == 0
                          ? 'Today'
                          : DateFormat('EEE d MMM').format(date),
                    ),
                    selected: day == date,
                    onSelected: (_) => selectDay(date),
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Legend('Free', _free, Icons.add),
                _Legend('Booked', _booked, Icons.lock_outline),
                _Legend('Mine', _mine, Icons.person_outline),
              ],
            ),
            const SizedBox(height: 12),
            ...rooms.when(
              loading: () => [const Center(child: CircularProgressIndicator())],
              error: (_, _) => [
                const Text('Could not load study rooms.'),
                TextButton(
                  onPressed: () => ref.invalidate(roomsProvider),
                  child: const Text('Retry'),
                ),
              ],
              data: (items) => items.isEmpty
                  ? [const Text('No rooms have been added yet.')]
                  : [
                      for (final room in items)
                        _RoomCard(
                          room: room,
                          day: day,
                          now: now,
                          student: student,
                          asAdmin: asAdmin,
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

const _free = Color(0xFFE0F3E8);
const _booked = Color(0xFFFFE1DE);
const _mine = Color(0xFFDCEAFF);

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 5,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Icon(icon, size: 14),
        ),
      ),
      Text(label),
    ],
  );
}

class _RoomCard extends ConsumerWidget {
  const _RoomCard({
    required this.room,
    required this.day,
    required this.now,
    required this.student,
    required this.asAdmin,
  });

  final Room room;
  final DateTime day;
  final DateTime now;
  final Student student;
  final bool asAdmin;

  Future<void> _openSlot(
    BuildContext context,
    WidgetRef ref,
    DateTime start,
    Booking? booking,
  ) async {
    final time = DateFormat('EEE d MMM, h:mm a').format(campusTime(start));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          booking == null ? 'Book ${room.name}?' : 'Cancel this booking?',
        ),
        content: Text(
          booking == null
              ? '$time · 30 minutes'
              : '${room.name}\n$time\nBooked by ${booking.userName}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(booking == null ? 'Book slot' : 'Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final action = ref.read(bookingActionProvider.notifier);
    if (booking == null) {
      await action.book(student, room, start);
    } else {
      await action.cancel(student, booking.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = roomDayProvider((roomId: room.id, date: dayKey(day)));
    final busy = ref.watch(bookingActionProvider).isLoading;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(room.name, style: Theme.of(context).textTheme.titleMedium),
            Text('Floor ${room.floor} · ${room.capacity} seats'),
            const SizedBox(height: 10),
            ref
                .watch(provider)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('Availability unavailable. Retry'),
                  ),
                  data: (items) {
                    final bookings = {
                      for (final item in items)
                        if (item.statusAt(now) == 'active')
                          item.start.millisecondsSinceEpoch: item,
                    };
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 4,
                        children: List.generate(slotCount, (index) {
                          final start = startOfSlot(day, index);
                          final time = DateFormat('HH:mm')
                              .format(campusTime(start));
                          final booking =
                              bookings[start.millisecondsSinceEpoch];
                          final mine = booking?.userId == student.uid;
                          final closed = booking == null && !start.isAfter(now);
                          final canTap =
                              !busy &&
                              (booking == null
                                  ? !asAdmin && !closed
                                  : (mine || asAdmin) &&
                                        booking.canCancelAt(
                                          now,
                                          asAdmin: asAdmin,
                                        ));
                          final (color, icon, status) = switch ((
                            closed,
                            mine,
                            booking != null,
                          )) {
                            (true, _, _) => (
                              Colors.black12,
                              Icons.remove,
                              'closed',
                            ),
                            (_, true, _) => (
                              _mine,
                              Icons.person_outline,
                              'booked by you',
                            ),
                            (_, _, true) => (
                              _booked,
                              Icons.lock_outline,
                              'booked',
                            ),
                            _ => (_free, Icons.add, 'free'),
                          };
                          return Semantics(
                            label: '$time, $status',
                            button: canTap,
                            child: Tooltip(
                              message: '$time · $status',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: canTap
                                    ? () => _openSlot(
                                        context,
                                        ref,
                                        start,
                                        booking,
                                      )
                                    : null,
                                child: Ink(
                                  width: 50,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(icon, size: 14),
                                      Text(time),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
