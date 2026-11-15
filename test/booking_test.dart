import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iba_roombook/roombook/domain/booking.dart';
import 'package:iba_roombook/roombook/presentation/providers.dart';

const student = Student('student-1', 'Test student', false);
const room = Room('room-1', 'Test room', 1, 4);
final start = DateTime.utc(2026, 12, 1, 7);

Booking activeBooking(String id, DateTime time) => Booking(
  id: id,
  roomId: room.id,
  start: time,
  end: time.add(slotLength),
  userId: student.uid,
  userName: student.name,
  status: 'active',
);

void main() {
  test(
    'the notifier exposes the message when another student booked first',
    () async {
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(
            _FakeRepository(error: slotTaken),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bookingActionProvider.future);

      await container
          .read(bookingActionProvider.notifier)
          .book(student, room, start);

      expect(container.read(bookingActionProvider).error, slotTaken);
    },
  );

  test(
    'the third booking is rejected even if both holds are on other days',
    () {
      final holds = [
        activeBooking('first', start.add(const Duration(days: 1))),
        activeBooking('second', start.add(const Duration(days: 2))),
      ];
      expect(() => availableHold(holds, start), throwsA(same(bookingLimit)));
    },
  );

  test('an active booking expires at slotEnd and its hold can be reused', () {
    final booking = activeBooking('first', start);
    final next = activeBooking('second', start.add(const Duration(days: 1)));

    expect(booking.statusAt(start), 'active');
    expect(booking.statusAt(booking.end), 'expired');
    expect(availableHold([booking, next], booking.end), 0);
  });

  test(
    'owner cancellation closes at slotStart while admin can still cancel',
    () {
      final booking = activeBooking('first', start);

      expect(booking.canCancelAt(start, asAdmin: false), isFalse);
      expect(booking.canCancelAt(start, asAdmin: true), isTrue);
      expect(booking.canCancelAt(booking.end, asAdmin: true), isFalse);
    },
  );

  test('the final slot ends at 9 pm Karachi time on the selected day', () {
    final day = libraryDay(DateTime.utc(2026, 12, 1, 21));
    final last = startOfSlot(day, slotCount - 1);
    expect(dayKey(day), '2026-12-02');
    expect(campusTime(last.add(slotLength)), DateTime.utc(2026, 12, 2, 21));
  });
}

class _FakeRepository implements BookingRepository {
  _FakeRepository({required this.error});

  final BookingException error;

  @override
  Future<void> book(Student student, Room room, DateTime start) async =>
      throw error;

  @override
  Future<void> cancel(Student student, String bookingId) =>
      throw UnimplementedError();

  @override
  Future<BookingPage> history(String uid, DateTime cutoff, {Object? cursor}) =>
      throw UnimplementedError();

  @override
  Stream<List<Booking>> watchRoomDay(RoomDay key) => throw UnimplementedError();

  @override
  Stream<List<Room>> watchRooms() => throw UnimplementedError();

  @override
  Stream<List<Booking>> watchUpcoming(String uid, DateTime now) =>
      throw UnimplementedError();
}
