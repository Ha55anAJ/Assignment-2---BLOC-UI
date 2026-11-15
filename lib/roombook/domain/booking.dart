const slotLength = Duration(minutes: 30);
const slotCount = 24;
const campusOffset = Duration(hours: 5);

/// Library dates use Karachi time regardless of the phone's time zone.
DateTime campusTime(DateTime instant) => instant.toUtc().add(campusOffset);

DateTime libraryDay(DateTime instant) {
  final local = campusTime(instant);
  return DateTime.utc(local.year, local.month, local.day);
}

String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);

DateTime startOfSlot(DateTime day, int index) => day
    .add(const Duration(hours: 9))
    .add(slotLength * index)
    .subtract(campusOffset);

String slotKey(String roomId, DateTime start) =>
    '${roomId}_${start.millisecondsSinceEpoch}';

typedef RoomDay = ({String roomId, String date});

class Room {
  const Room(this.id, this.name, this.floor, this.capacity);

  final String id;
  final String name;
  final int floor;
  final int capacity;
}

class Student {
  const Student(this.uid, this.name, this.isAdmin);

  final String uid;
  final String name;
  final bool isAdmin;
}

class Booking {
  const Booking({
    required this.id,
    required this.roomId,
    required this.start,
    required this.end,
    required this.userId,
    required this.userName,
    required this.status,
  });

  final String id;
  final String roomId;
  final DateTime start;
  final DateTime end;
  final String userId;
  final String userName;
  final String status;

  /// Expiry is derived so that opening the app never rewrites booking history.
  String statusAt(DateTime now) =>
      status == 'active' && !end.isAfter(now) ? 'expired' : status;

  bool canCancelAt(DateTime now, {required bool asAdmin}) =>
      statusAt(now) == 'active' && (asAdmin || start.isAfter(now));
}

class BookingPage {
  const BookingPage(this.bookings, this.cursor, this.hasMore);

  final List<Booking> bookings;
  final Object? cursor;
  final bool hasMore;
}

class BookingException implements Exception {
  const BookingException(this.message);

  final String message;

  @override
  String toString() => message;
}

const slotTaken = BookingException(
  'Someone just booked this — pick another slot.',
);
const bookingLimit = BookingException('You already have 2 active bookings.');
const slotUnavailable = BookingException('This slot is no longer bookable.');
const cannotCancel = BookingException(
  'This booking can no longer be cancelled.',
);

/// The transaction reads both holds, even if the new booking only uses one.
int availableHold(List<Booking?> holds, DateTime now) {
  final index = holds.indexWhere(
    (booking) => booking == null || booking.statusAt(now) != 'active',
  );
  if (index == -1) throw bookingLimit;
  return index;
}

abstract interface class BookingRepository {
  Stream<List<Room>> watchRooms();
  Stream<List<Booking>> watchRoomDay(RoomDay key);
  Stream<List<Booking>> watchUpcoming(String uid, DateTime now);
  Future<BookingPage> history(String uid, DateTime cutoff, {Object? cursor});
  Future<void> book(Student student, Room room, DateTime start);
  Future<void> cancel(Student student, String bookingId);
}
