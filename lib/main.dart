import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'roombook/presentation/auth_screen.dart';
import 'roombook/presentation/providers.dart';

Future<void> main() async {
  // Firebase needs the Flutter engine before plugin calls can be made.
  WidgetsFlutterBinding.ensureInitialized();
  const emulatorHost = String.fromEnvironment('EMULATOR_HOST');
  final options = DefaultFirebaseOptions.currentPlatform;
  final app = await Firebase.initializeApp(
    name: emulatorHost.isEmpty ? null : 'demo-iba-roombook',
    options: emulatorHost.isEmpty
        ? options
        : options.copyWith(
            apiKey: 'demo-api-key',
            projectId: 'demo-iba-roombook',
            authDomain: 'demo-iba-roombook.firebaseapp.com',
          ),
  );

  if (emulatorHost.isNotEmpty) {
    await FirebaseAuth.instanceFor(app: app)
        .useAuthEmulator(emulatorHost, 9099);
    FirebaseFirestore.instanceFor(app: app)
        .useFirestoreEmulator(emulatorHost, 8080);
  }

  runApp(
    ProviderScope(
      overrides: [firebaseAppProvider.overrideWithValue(app)],
      child: const RoomBookApp(),
    ),
  );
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
