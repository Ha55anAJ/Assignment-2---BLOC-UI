# IBA RoomBook

A Flutter app for booking 30-minute study-room slots at the IBA library.
FlutterFire connects it to the Assignment 3 project, `app-dev-exam`.
Firebase Auth keeps the session and Riverpod keeps the room grid, My Bookings
and admin grid in sync with Firestore.

## Run locally

```sh
flutter pub get
flutter analyze
flutter test
```

For the Firebase emulators, use Java 21+ with the current Firebase CLI, or
`npx firebase-tools@13.35.1` with Java 17.

```sh
firebase emulators:start --only auth,firestore --project demo-iba-roombook
```

In a second terminal:

```sh
python3 tool/seed_rooms.py 9060
flutter run -d chrome --dart-define=EMULATOR_HOST=127.0.0.1
```

Use the same host for an iOS Simulator and `10.0.2.2` for the Android Emulator.
Sign up using two different test addresses ending in `@iba.edu.pk` or an IBA
subdomain such as `@khi.iba.edu.pk`. For the admin demo, set the second test
account's `users/{uid}.role` to `admin` in the Firestore emulator UI at
`http://127.0.0.1:4000`. The app picks up the change live.

## Shared Firebase project

Before running against the hosted project, deploy `rules.txt` and the composite
indexes, then wait for the indexes to finish building. The shared rules file
includes the existing Assignment 3 rules.

```sh
firebase deploy --only firestore:rules,firestore:indexes --project app-dev-exam
```

Email/password sign-in is enabled on `app-dev-exam`. Seed the six rooms in the
Firebase console using the table below. Run `flutter run` without the
`EMULATOR_HOST` flag. Use a second IBA test account and promote only that profile
in the Firebase console to test admin mode.

The form checks the IBA email domain before calling Firebase Auth. A client can
bypass a form check, so the rules also check the email domain in the authenticated
token for profile creation and booking. An address matching the domain does not
prove ownership. A production app should also require a verified IBA email.

## Room seed

The working roll-number suffix is **9060**, inferred from the IBA email in the
repo’s Git configuration. Confirm the suffix before using these seed values for
submission. Capacity is `(9060 % 8) + 2 = 6` on both floors.

| Document ID and name | Floor | Capacity |
| --- | --- | --- |
| Room-9060-1 | 1 | 6 |
| Room-9060-2 | 2 | 6 |
| Room-9060-3 | 1 | 6 |
| Room-9060-4 | 2 | 6 |
| Room-9060-5 | 1 | 6 |
| Room-9060-6 | 2 | 6 |

## Firestore model

- `rooms/{roomId}` has `name`, `floor` and `capacity`.
- `users/{uid}` has `uid`, `email`, `name` and `role`. Client profile writes
  can only set the initial role to `student`. An existing profile can change its
  name only.
- `bookings/{bookingId}` has `roomId`, a Karachi calendar `date`,
  Timestamp fields `slotStart`, `slotEnd` and `createdAt`, plus `userId`,
  `userName`, `status` and `hold`.
- `slotLocks/{roomId}_{startMillis}` points to the booking for that slot.
  `bookingLimits/{uid}/holds/{0|1}` points to the bookings occupying the
  student's two holds across all dates.

Calendar dates use Karachi time. The day has 24 starts from 09:00 through 20:30.
The availability and upcoming screens subscribe to indexed Firestore queries.
History reads the previous ten bookings at a time using
`startAfterDocument`. A booking still marked active at its end time is shown as
expired and stops counting toward the limit. A production system should use a
scheduled Cloud Function to persist expiry.

## How the transaction works

1. Read the deterministic slot lock and its booking from inside the transaction.
   Everybody competing for that slot reads the same document.
2. Read the current student's two hold documents and any booking each points to.
   FlutterFire's transaction API takes a document reference in
   `Transaction.get`. Two fixed holds let you check the whole cap inside the
   transaction without placing a regular query outside its read set.
3. If the slot is occupied or both holds are in use, return that error. Otherwise
   write the booking, slot lock and chosen hold together. The rules use
   `getAfter` to verify that all three writes agree. They also prevent replacing
   a pointer while the previous booking is still active.
4. If two transactions read the same free slot before either commits, Firestore
   retries the one that lost. The retry reads the winner's lock and surfaces
   “Someone just booked this — pick another slot.” The same retry mechanism
   handles one student trying to book different slots simultaneously.
5. Cancellation flips the status to `cancelled` and leaves the original booking
   document in history. A later transaction can reuse its slot and hold. A
   student can cancel their own booking before its start. An admin can also
   force-cancel somebody else's booking before its end.

## Viva checklist

- Sign in as different students on two devices. Choose the same future room
  and open the confirmation dialog on both. Confirm together. One succeeds,
  and the other sees the conflict message. Verify the grids and My Bookings
  update without refreshing.
- Fill both holds with bookings on different days. Try a third. Cancel one and
  confirm you can immediately book again.
- Promote one account through the Firebase console. Check that it gains the
  Admin tab and can cancel a booking made by the other account.
- For a change to 20-minute slots, trace the duration and slot count in
  `booking.dart`, the slot labels, the time validation in `rules.txt` and
  the tests around the last start and expiry.

### Transaction issue reproduced during development

During the two-session test, one transaction won the slot, but an exception
thrown inside the losing callback could cross FlutterFire's web bridge as a
generic error. The repository now returns the expected failure from the
transaction, then throws it on the Dart side so the notifier can display the
specific message.

### Personal design note

Add 3–5 bullets in your own words after reproducing the race. Record the bug
you hit, what you observed on each device, and the code change you made and
verified.

## References

- [Flutter forms and validation](https://docs.flutter.dev/cookbook/forms/validation)
- [FlutterFire password authentication](https://firebase.google.com/docs/auth/flutter/password-auth)
- [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions)
- [Firestore rules conditions and getAfter](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Riverpod StreamProvider](https://riverpod.dev/docs/providers/stream_provider)
