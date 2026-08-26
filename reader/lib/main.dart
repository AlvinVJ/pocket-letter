import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:pocket_letter_reader/envelope_open.dart';
import 'package:pocket_letter_reader/firebase_options.dart';
import 'package:pocket_letter_reader/letter_view.dart';
import 'package:pocket_letter_reader/name_gate.dart';
import 'package:pocket_letter_reader/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const PocketLetterApp());
}

class PocketLetterApp extends StatelessWidget {
  const PocketLetterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Letter',
      debugShowCheckedModeBanner: false,
      theme: sanctuaryTheme(),
      home: const ReaderHome(),
    );
  }
}

class ReaderHome extends StatefulWidget {
  const ReaderHome({super.key});

  @override
  State<ReaderHome> createState() => _ReaderHomeState();
}

enum _ReaderPhase { gate, opening, letter }

class _ReaderHomeState extends State<ReaderHome> {
  String? _userId;
  _ReaderPhase _phase = _ReaderPhase.gate;

  void _enter(String userId) {
    setState(() {
      _userId = userId;
      _phase = _ReaderPhase.opening;
    });
  }

  void _openingDone() {
    if (_phase != _ReaderPhase.opening) return;
    setState(() => _phase = _ReaderPhase.letter);
  }

  void _reset() {
    setState(() {
      _userId = null;
      _phase = _ReaderPhase.gate;
    });
  }

  Widget _child() {
    final userId = _userId;
    switch (_phase) {
      case _ReaderPhase.gate:
        return NameGate(key: const ValueKey('gate'), onEnter: _enter);
      case _ReaderPhase.opening:
        return EnvelopeOpen(
          key: ValueKey('opening:$userId'),
          name: userId!,
          onDone: _openingDone,
        );
      case _ReaderPhase.letter:
        return LetterView(
          key: ValueKey('letter:$userId'),
          userId: userId!,
          onReturn: _reset,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: _child(),
      ),
    );
  }
}
