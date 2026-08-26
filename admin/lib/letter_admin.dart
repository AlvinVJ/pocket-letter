import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LetterDraft {
  LetterDraft({this.body, this.gifUrl});
  final String? body;
  final String? gifUrl;
}

String? normalizeGifUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
    return null;
  }
  return url;
}

String nameToUserId(String raw) {
  return raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
}

bool isPermissionDenied(Object err) {
  return err is FirebaseException && err.code == 'permission-denied';
}

class PointerMeta {
  PointerMeta({
    required this.userId,
    required this.latestDropId,
    required this.updatedAt,
    required this.lastOpenedAt,
    required this.exists,
  });

  final String userId;
  final String? latestDropId;
  final DateTime? updatedAt;
  final DateTime? lastOpenedAt;
  final bool exists;

  bool get opened => lastOpenedAt != null;
}

class CommentVersion {
  CommentVersion({
    required this.body,
    required this.createdAt,
  });

  final String body;
  final DateTime? createdAt;
}

class HistoryItem {
  HistoryItem({
    required this.messageId,
    required this.body,
    required this.createdAt,
    required this.isLatest,
    required this.unread,
    required this.comments,
    this.gifUrl,
  });

  final String messageId;
  final String body;
  final DateTime? createdAt;
  final bool isLatest;
  final bool unread;
  final List<CommentVersion> comments;
  final String? gifUrl;
}

class LetterAdmin {
  LetterAdmin({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _pointer(String userId) {
    return _db.collection('pocket-letter').doc('${userId}Drop');
  }

  Future<PointerMeta> loadMeta(String userId) async {
    final snap = await _pointer(userId).get();
    if (!snap.exists) {
      return PointerMeta(
        userId: userId,
        latestDropId: null,
        updatedAt: null,
        lastOpenedAt: null,
        exists: false,
      );
    }
    final data = snap.data() ?? {};
    final raw = data['latestDropId'];
    final latestDropId = raw is String ? raw.trim() : null;
    DateTime? messageOpenedAt;
    if (latestDropId != null && latestDropId.isNotEmpty) {
      final msg = await _pointer(userId).collection('messages').doc(latestDropId).get();
      messageOpenedAt = _toDate(msg.data()?['lastOpenedAt']);
    }
    return PointerMeta(
      userId: userId,
      latestDropId: latestDropId,
      updatedAt: _toDate(data['updatedAt']),
      lastOpenedAt: messageOpenedAt ?? _toDate(data['lastOpenedAt']),
      exists: true,
    );
  }

  Future<LetterDraft?> loadLatestDraft(String userId) async {
    final meta = await loadMeta(userId);
    final id = meta.latestDropId;
    if (id == null || id.isEmpty) return null;
    final msg = await _pointer(userId).collection('messages').doc(id).get();
    final data = msg.data();
    if (data == null) return null;
    return LetterDraft(
      body: data['body'] as String?,
      gifUrl: normalizeGifUrl(data['gifUrl'] as String? ?? ''),
    );
  }

  Future<void> publish(String userId, String body, {String? gifUrl}) async {
    final pointerRef = _pointer(userId);
    final messageRef = pointerRef.collection('messages').doc();
    final batch = _db.batch();
    batch.set(messageRef, {
      'body': body.trim(),
      'gifUrl': gifUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'lastOpenedAt': null,
      'commentVersions': <Map<String, dynamic>>[],
    });
    final pointerUpdate = <String, dynamic>{
      'latestDropId': messageRef.id,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    batch.set(pointerRef, pointerUpdate, SetOptions(merge: true));
    await batch.commit();
  }

  Future<List<String>> listRecipients() async {
    final snap = await _db.collection('pocket-letter').get();
    final ids = <String>{};
    for (final doc in snap.docs) {
      if (doc.id.endsWith('Drop')) {
        ids.add(doc.id.substring(0, doc.id.length - 4));
      }
    }
    final list = ids.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<CommentVersion> _commentsFromMessage(Map<String, dynamic> data) {
    final raw = data['commentVersions'];
    if (raw is! List) return [];
    final versions = raw
        .whereType<Map>()
        .map((item) {
          final map = Map<String, dynamic>.from(item);
          return CommentVersion(
            body: map['body'] as String? ?? '',
            createdAt: _toDate(map['createdAt']),
          );
        })
        .toList();
    return versions.reversed.toList();
  }

  Future<List<CommentVersion>> _legacyComments(String userId, String messageId) async {
    try {
      final snap = await _pointer(userId)
          .collection('messages')
          .doc(messageId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .get();
      return snap.docs.map((doc) {
        final data = doc.data();
        return CommentVersion(
          body: data['body'] as String? ?? '',
          createdAt: _toDate(data['createdAt']),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<HistoryItem>> listMessages(String userId) async {
    final meta = await loadMeta(userId);
    if (!meta.exists) return [];
    final snap = await _pointer(userId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final items = <HistoryItem>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final isLatest = doc.id == meta.latestDropId;
      var comments = _commentsFromMessage(data);
      if (comments.isEmpty) {
        comments = await _legacyComments(userId, doc.id);
        if (comments.isNotEmpty) {
          try {
            await _copyLegacyComments(userId, doc.id, comments);
          } catch (_) {}
        }
      }
      items.add(
        HistoryItem(
          messageId: doc.id,
          body: data['body'] as String? ?? '',
          createdAt: _toDate(data['createdAt']),
          isLatest: isLatest,
          unread: _toDate(data['lastOpenedAt']) == null,
          comments: comments,
          gifUrl: normalizeGifUrl(data['gifUrl'] as String? ?? ''),
        ),
      );
    }
    return items;
  }

  Future<void> _copyLegacyComments(
    String userId,
    String messageId,
    List<CommentVersion> newestFirst,
  ) async {
    final chronological = newestFirst.reversed
        .map(
          (c) => {
            'body': c.body,
            'createdAt': c.createdAt != null
                ? Timestamp.fromDate(c.createdAt!)
                : Timestamp.now(),
          },
        )
        .toList();
    await _pointer(userId).collection('messages').doc(messageId).update({
      'commentVersions': chronological,
    });
  }

  Future<void> restore(String userId, String messageId) async {
    final id = messageId.trim();
    if (id.isEmpty) return;
    await _pointer(userId).set({
      'latestDropId': id,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

Future<void> signInWithGoogle() async {
  final provider = GoogleAuthProvider();
  await FirebaseAuth.instance.signInWithPopup(provider);
}

Future<void> signOutAdmin() async {
  await FirebaseAuth.instance.signOut();
}
