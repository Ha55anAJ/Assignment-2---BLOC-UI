import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/booking.dart';

class FirestoreBookingRepository implements BookingRepository {
  FirestoreBookingRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');

  Booking _booking(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Booking(
      id: doc.id,
      roomId: data['roomId'] as String,
      start: (data['slotStart'] as Timestamp).toDate(),
      end: (data['slotEnd'] as Timestamp).toDate(),
      userId: data['userId'] as String,
      userName: data['userName'] as String,
      status: data['status'] as String,
    );
  }

  @override
  Stream<List<Room>> watchRooms() => _db
      .collection('rooms')
      .orderBy('name')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return Room(
            doc.id,
            data['name'] as String,
            data['floor'] as int,
            data['capacity'] as int,
          );
        }).toList(),
      );

  @override
  Stream<List<Booking>> watchRoomDay(RoomDay key) => _bookings
      .where('roomId', isEqualTo: key.roomId)
      .where('date', isEqualTo: key.date)
      .where('status', isEqualTo: 'active')
      .orderBy('slotStart')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_booking).toList());

  @override
  Stream<List<Booking>> watchUpcoming(String uid, DateTime now) => _bookings
      .where('userId', isEqualTo: uid)
      .where('slotEnd', isGreaterThan: Timestamp.fromDate(now))
      .orderBy('slotEnd')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_booking).toList());

  @override
  Future<BookingPage> history(
    String uid,
    DateTime cutoff, {
    Object? cursor,
  }) async {
    var query = _bookings
        .where('userId', isEqualTo: uid)
        .where('slotEnd', isLessThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('slotEnd', descending: true)
        .limit(10);
    if (cursor case final DocumentSnapshot<Map<String, dynamic>> last) {
      query = query.startAfterDocument(last);
    }
    final result = await query.get();
    return BookingPage(
      result.docs.map(_booking).toList(),
      result.docs.isEmpty ? cursor : result.docs.last,
      result.docs.length == 10,
    );
  }

  @override
  Future<void> book(Student student, Room room, DateTime start) async {
    final slot = _db.collection('slotLocks').doc(slotKey(room.id, start));
    final holds = _db
        .collection('bookingLimits')
        .doc(student.uid)
        .collection('holds');
    final holdRefs = [holds.doc('0'), holds.doc('1')];
    final newBooking = _bookings.doc();

    // The callback can run again if another client changes a document we read.
    // Keep UI changes outside it, and finish every read before making writes.
    Future<BookingException?> attempt() =>
        _db.runTransaction((transaction) async {
          final now = DateTime.now();
          final day = libraryDay(start);
          final today = libraryDay(now);
          final validTime = List.generate(
            slotCount,
            (i) => startOfSlot(day, i),
          ).any((time) => time.isAtSameMomentAs(start));
          if (!start.isAfter(now) ||
              day.isBefore(today) ||
              day.difference(today).inDays > 6 ||
              !validTime) {
            return slotUnavailable;
          }

          Future<Booking?> readHold(
            DocumentReference<Map<String, dynamic>> reference,
          ) async {
            final pointer = await transaction.get(reference);
            if (!pointer.exists) return null;
            final booking = await transaction.get(
              _bookings.doc(pointer.data()!['bookingId'] as String),
            );
            return _booking(booking);
          }

          // Every client uses the same lock for this room and start time.
          final previous = await readHold(slot);
          if (previous?.statusAt(now) == 'active') return slotTaken;
          final currentHolds = <Booking?>[];
          for (final hold in holdRefs) {
            currentHolds.add(await readHold(hold));
          }
          // FlutterFire transactions read document references. Two fixed holds
          // let the transaction check the entire per-user cap across all dates.
          final int holdIndex;
          try {
            holdIndex = availableHold(currentHolds, now);
          } on BookingException catch (error) {
            return error;
          }

          transaction.set(newBooking, {
            'roomId': room.id,
            'date': dayKey(day),
            'slotStart': Timestamp.fromDate(start),
            'slotEnd': Timestamp.fromDate(start.add(slotLength)),
            'userId': student.uid,
            'userName': student.name,
            'status': 'active',
            'createdAt': FieldValue.serverTimestamp(),
            'hold': holdIndex.toString(),
          });
          transaction.set(slot, {'bookingId': newBooking.id});
          transaction.set(holdRefs[holdIndex], {'bookingId': newBooking.id});
          return null;
        });
    BookingException? failure;
    try {
      failure = await attempt();
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      // Rules can reject a stale commit before the SDK receives a transaction
      // conflict. Re-read once so we can tell if the slot or a hold was taken.
      failure = await attempt();
    }
    // Report domain errors outside the SDK callback so FlutterFire preserves
    // the message on every platform, including the web JavaScript bridge.
    if (failure != null) throw failure;
  }

  @override
  Future<void> cancel(Student student, String bookingId) async {
    final failure = await _db.runTransaction<BookingException?>((
      transaction,
    ) async {
      final reference = _bookings.doc(bookingId);
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) return cannotCancel;
      final booking = _booking(snapshot);
      if ((!student.isAdmin && booking.userId != student.uid) ||
          !booking.canCancelAt(DateTime.now(), asAdmin: student.isAdmin)) {
        return cannotCancel;
      }
      // The next transaction can reuse both pointers once it reads this status.
      transaction.update(reference, {'status': 'cancelled'});
      return null;
    });
    if (failure != null) throw failure;
  }
}
