import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'roombook/presentation/auth_screen.dart';

Future<void> main() async {
  // Firebase needs the Flutter engine before plugin calls can be made.
  WidgetsFlutterBinding.ensureInitialized();
  const emulatorHost = String.fromEnvironment('EMULATOR_HOST');
  final options = DefaultFirebaseOptions.currentPlatform;
  await Firebase.initializeApp(
    options: emulatorHost.isEmpty
        ? options
        : options.copyWith(projectId: 'demo-iba-roombook'),
  );

  if (emulatorHost.isNotEmpty) {
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
  }

  runApp(const ProviderScope(child: RoomBookApp()));
}

class RoomBookApp extends StatelessWidget {
  const RoomBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IBA RoomBook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF185344)),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const SessionGate(),
    );
  }
}
