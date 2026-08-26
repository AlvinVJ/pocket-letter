import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthRefresh extends ChangeNotifier {
  AuthRefresh() {
    _sub = FirebaseAuth.instance.authStateChanges().listen((_) => notifyListeners());
  }

  late final StreamSubscription<User?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class RecipientSession extends ChangeNotifier {
  RecipientSession({String initial = ''}) : _userId = initial;

  String _userId;
  String get userId => _userId;

  void setUserId(String value) {
    final next = nameSanitize(value);
    if (next == _userId) return;
    _userId = next.isEmpty ? _userId : next;
    notifyListeners();
  }

  static String nameSanitize(String raw) =>
      raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
}
