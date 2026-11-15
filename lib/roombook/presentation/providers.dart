import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_session.dart';
import '../data/firestore_booking_repository.dart';
import '../domain/booking.dart';

final sessionProvider = Provider(
  (ref) => FirebaseSession(FirebaseAuth.instance, FirebaseFirestore.instance),
);

final accountProvider = StreamProvider(
  (ref) => ref.watch(sessionProvider).watchAccount(),
);

final studentProvider = StreamProvider.autoDispose.family<Student?, String>(
  (ref, uid) => ref.watch(sessionProvider).watchStudent(uid),
);

final repositoryProvider = Provider<BookingRepository>(
  (ref) => FirestoreBookingRepository(FirebaseFirestore.instance),
);

final roomsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(repositoryProvider).watchRooms(),
);

final roomDayProvider = StreamProvider.autoDispose
    .family<List<Booking>, RoomDay>(
      (ref, key) => ref.watch(repositoryProvider).watchRoomDay(key),
    );

final upcomingProvider = StreamProvider.autoDispose
    .family<List<Booking>, ({String uid, DateTime now})>(
      (ref, input) =>
          ref.watch(repositoryProvider).watchUpcoming(input.uid, input.now),
    );

final clockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 15), (_) => DateTime.now());
});

final bookingActionProvider = AsyncNotifierProvider<BookingAction, void>(
  BookingAction.new,
);

class BookingAction extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> book(Student student, Room room, DateTime start) =>
      _run(() => ref.read(repositoryProvider).book(student, room, start));

  Future<void> cancel(Student student, String bookingId) =>
      _run(() => ref.read(repositoryProvider).cancel(student, bookingId));

  Future<void> _run(Future<void> Function() operation) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(operation);
  }
}
