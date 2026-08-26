import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/letter_gif.dart';
import 'package:pocket_letter_admin/session.dart';
import 'package:pocket_letter_admin/theme.dart';
import 'package:pocket_letter_admin/widgets/recipient_picker.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.session});

  final RecipientSession session;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _store = LetterAdmin();
  late Future<List<HistoryItem>> _future;
  late Future<List<String>> _recipientsFuture;

  @override
  void initState() {
    super.initState();
    _recipientsFuture = _store.listRecipients();
    _future = _store.listMessages(widget.session.userId);
    widget.session.addListener(_reload);
  }

  void _reload() {
    setState(() {
      _recipientsFuture = _store.listRecipients();
      _future = _store.listMessages(widget.session.userId);
    });
  }

  @override
  void dispose() {
    widget.session.removeListener(_reload);
    super.dispose();
  }

  Future<void> _restore(HistoryItem item) async {
    try {
      await _store.restore(widget.session.userId, item.messageId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This letter is now the current one.')),
      );
      _reload();
    } catch (err) {
      if (!mounted) return;
      final msg = isPermissionDenied(err)
          ? 'Not authorized.'
          : err.toString();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Your Messages',
            style: GoogleFonts.epilogue(
              fontSize: 28,
              fontWeight: FontWeight.w500,
              color: kOnSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A record of thoughts you\'ve sent...',
            style: GoogleFonts.beVietnamPro(fontSize: 16, color: kOnSurfaceVariant),
          ),
          const SizedBox(height: 16),
          RecipientPicker(
            session: widget.session,
            recipients: _recipientsFuture,
          ),
          const SizedBox(height: 20),
          FutureBuilder<List<HistoryItem>>(
            future: _future,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final items = snapshot.data!;
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Text(
                    'No history yet. Write a letter first.',
                    style: GoogleFonts.beVietnamPro(color: kOnSurfaceVariant),
                  ),
                );
              }
              return Column(
                children: items.map((item) => _HistoryCard(item: item, onRestore: () => _restore(item))).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.onRestore});

  final HistoryItem item;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final date = item.createdAt == null
        ? ''
        : DateFormat('MMM d, h:mm a').format(item.createdAt!.toLocal());
    return Card(
      color: kSurfaceLowest,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: kOutlineVariant.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(item.unread ? 'Unread' : 'Viewed'),
                  backgroundColor: item.unread ? kSecondaryContainer : kViewedGreenBg,
                  labelStyle: TextStyle(
                    color: item.unread ? kOnSecondaryContainer : kViewedGreen,
                    fontSize: 12,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Text(date, style: GoogleFonts.beVietnamPro(fontSize: 12, color: kOutline)),
                const Spacer(),
                IconButton(
                  tooltip: 'Restore this letter',
                  onPressed: onRestore,
                  icon: const Icon(Icons.settings_backup_restore, color: Color(0xFF695B5B)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.beVietnamPro(fontSize: 16, color: kOnSurface, height: 1.4),
            ),
            if (item.gifUrl != null) ...[
              const SizedBox(height: 12),
              LetterGif(url: item.gifUrl!),
            ],
            if (item.comments.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Responses (${item.comments.length})',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...item.comments.asMap().entries.map((entry) {
                final i = entry.key;
                final comment = entry.value;
                final when = comment.createdAt == null
                    ? ''
                    : DateFormat('MMM d, h:mm a').format(comment.createdAt!.toLocal());
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kOutlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        i == 0
                            ? 'Latest${when.isEmpty ? '' : ' · $when'}'
                            : 'Earlier${when.isEmpty ? '' : ' · $when'}',
                        style: GoogleFonts.beVietnamPro(fontSize: 11, color: kOutline),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        comment.body,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 14,
                          color: kOnSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
