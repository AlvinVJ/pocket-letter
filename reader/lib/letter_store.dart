import 'package:cloud_firestore/cloud_firestore.dart';

class Letter {
  Letter({
    required this.id,
    required this.messageId,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
    this.gifUrl,
    this.latestComment,
  });

  final String id;
  final String? messageId;
  final String? body;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? gifUrl;
  final Comment? latestComment;

  bool get hasMessage =>
      messageId != null &&
      messageId!.isNotEmpty &&
      body != null &&
      body!.isNotEmpty;
}

class Comment {
  Comment({
    required this.body,
    required this.createdAt,
  });

  final String body;
  final DateTime? createdAt;
}

class LetterStore {
  LetterStore({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _pointer(String userId) {
    return _db.collection('pocket-letter').doc('${userId}Drop');
  }

  DocumentReference<Map<String, dynamic>> _message(String userId, String messageId) {
    return _pointer(userId).collection('messages').doc(messageId);
  }

  Future<bool> dropExists(String userId) async {
    final snap = await _pointer(userId).get();
    return snap.exists;
  }

  Future<Letter> getLetter(String userId) async {
    final pointerSnap = await _pointer(userId).get();
    if (!pointerSnap.exists) {
      throw LetterMissingException();
    }

    final pointer = pointerSnap.data() ?? {};
    final updatedAt = _toDate(pointer['updatedAt']);
    final rawId = pointer['latestDropId'];
    final latestDropId = rawId is String ? rawId.trim() : '';

    if (latestDropId.isEmpty) {
      return Letter(
        id: userId,
        messageId: null,
        body: null,
        createdAt: null,
        updatedAt: updatedAt,
      );
    }

    final messageSnap = await _message(userId, latestDropId).get();
    if (!messageSnap.exists) {
      throw LetterMissingException();
    }

    final message = messageSnap.data() ?? {};
    final latest =
        _latestFromVersions(message['commentVersions']) ??
        await _legacyLatestComment(userId, latestDropId);

    return Letter(
      id: userId,
      messageId: latestDropId,
      body: message['body'] as String?,
      createdAt: _toDate(message['createdAt']),
      updatedAt: updatedAt,
      gifUrl: _gifUrl(message['gifUrl']),
      latestComment: latest,
    );
  }

  Future<void> recordOpen(String userId, String messageId) async {
    final pointerSnap = await _pointer(userId).get();
    if (!pointerSnap.exists) return;

    final latest = pointerSnap.data()?['latestDropId'];
    final latestId = latest is String ? latest.trim() : '';
    if (latestId != messageId) return;

    await _message(userId, messageId).update({
      'lastOpenedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Comment?> latestComment(String userId, String messageId) async {
    final snap = await _message(userId, messageId).get();
    final fromArray = _latestFromVersions(snap.data()?['commentVersions']);
    if (fromArray != null) return fromArray;
    return _legacyLatestComment(userId, messageId);
  }

  Future<void> submitComment(String userId, String messageId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    final ref = _message(userId, messageId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final existing = _asMaps(snap.data()?['commentVersions']);
      existing.add({
        'body': text,
        'createdAt': Timestamp.now(),
      });
      tx.update(ref, {'commentVersions': existing});
    });
  }

  Future<Comment?> _legacyLatestComment(String userId, String messageId) async {
    try {
      final snap = await _message(userId, messageId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      final data = snap.docs.first.data();
      return Comment(
        body: data['body'] as String? ?? '',
        createdAt: _toDate(data['createdAt']),
      );
    } catch (_) {
      return null;
    }
  }

  static Comment? _latestFromVersions(dynamic raw) {
    final versions = _asMaps(raw);
    if (versions.isEmpty) return null;
    final last = versions.last;
    return Comment(
      body: last['body'] as String? ?? '',
      createdAt: _toDate(last['createdAt']),
    );
  }

  static List<Map<String, dynamic>> _asMaps(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static String? _gifUrl(dynamic raw) {
    if (raw is! String) return null;
    final url = raw.trim();
    if (url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    return url;
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

String nameToUserId(String raw) {
  return raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
}

class LetterMissingException implements Exception {}
