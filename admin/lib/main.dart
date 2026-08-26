import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pocket_letter_admin/firebase_options.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/screens/history_screen.dart';
import 'package:pocket_letter_admin/screens/login_screen.dart';
import 'package:pocket_letter_admin/screens/preview_screen.dart';
import 'package:pocket_letter_admin/screens/settings_screen.dart';
import 'package:pocket_letter_admin/screens/write_screen.dart';
import 'package:pocket_letter_admin/session.dart';
import 'package:pocket_letter_admin/shell.dart';
import 'package:pocket_letter_admin/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const PocketLetterAdminApp());
}

class PocketLetterAdminApp extends StatefulWidget {
  const PocketLetterAdminApp({super.key});

  @override
  State<PocketLetterAdminApp> createState() => _PocketLetterAdminAppState();
}

class _PocketLetterAdminAppState extends State<PocketLetterAdminApp> {
  final _auth = AuthRefresh();
  final _session = RecipientSession();
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      refreshListenable: _auth,
      initialLocation: '/home',
      redirect: (context, state) {
        final loggedIn = FirebaseAuth.instance.currentUser != null;
        final loggingIn = state.matchedLocation == '/login';
        if (!loggedIn && !loggingIn) return '/login';
        if (loggedIn && loggingIn) return '/home';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
        GoRoute(
          path: '/preview',
          builder: (context, state) {
            final extra = state.extra;
            final draft = extra is LetterDraft ? extra : LetterDraft();
            return PreviewScreen(draft: draft);
          },
        ),
        ShellRoute(
          builder: (context, state, child) => AdminShell(child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => WriteScreen(session: _session),
            ),
            GoRoute(
              path: '/history',
              builder: (context, state) => HistoryScreen(session: _session),
            ),
            GoRoute(
              path: '/settings',
              builder: (context, state) => SettingsScreen(session: _session),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _auth.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Pocket Letter admin',
      debugShowCheckedModeBanner: false,
      theme: sanctuaryTheme(),
      routerConfig: _router,
    );
  }
}
