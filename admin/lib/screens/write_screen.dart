import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/session.dart';
import 'package:pocket_letter_admin/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WriteScreen extends StatefulWidget {
  const WriteScreen({super.key, required this.session});

  final RecipientSession session;

  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final _store = LetterAdmin();
  final _recipient = TextEditingController();
  final _body = TextEditingController();
  final _gif = TextEditingController();
  PointerMeta? _meta;
  bool _loading = false;
  bool _saving = false;
  String? _error;
  String? _status;

  @override
  void initState() {
    super.initState();
    _recipient.text = widget.session.userId;
    _loadPrefsThenMeta();
  }

  Future<void> _loadPrefsThenMeta() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('pl_admin_userId');
    if (saved != null && saved.isNotEmpty) {
      _recipient.text = saved;
      widget.session.setUserId(saved);
    }
    await _reload();
  }

  Future<void> _reload() async {
    final id = nameToUserId(_recipient.text);
    if (id.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      widget.session.setUserId(id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pl_admin_userId', id);
      final meta = await _store.loadMeta(id);
      final latest = await _store.loadLatestDraft(id);
      if (!mounted) return;
      setState(() {
        _meta = meta;
        if ((_body.text.isEmpty) && latest?.body != null) {
          _body.text = latest!.body!;
        }
        if (_gif.text.isEmpty && latest?.gifUrl != null) {
          _gif.text = latest!.gifUrl!;
        }
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = _friendly(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(Object err) {
    if (isPermissionDenied(err)) {
      return 'Not authorized. Sign in with the allowlisted Google account.';
    }
    return err.toString();
  }

  Future<void> _save() async {
    final id = nameToUserId(_recipient.text);
    final text = _body.text.trim();
    final gifRaw = _gif.text.trim();
    if (id.isEmpty || text.isEmpty) return;
    String? gifUrl;
    if (gifRaw.isNotEmpty) {
      gifUrl = normalizeGifUrl(gifRaw);
      if (gifUrl == null) {
        setState(() => _error = 'GIF link must be a full http or https URL.');
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
      _status = null;
    });
    try {
      await _store.publish(id, text, gifUrl: gifUrl);
      widget.session.setUserId(id);
      await _reload();
      if (!mounted) return;
      setState(() => _status = 'Saved. This will show the next time they open the reader.');
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = _friendly(err));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _recipient.dispose();
    _body.dispose();
    _gif.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    String openLabel = 'No drop yet';
    if (meta != null && meta.exists) {
      if (!meta.opened) {
        openLabel = 'Not opened yet';
      } else {
        openLabel =
            'Opened ${DateFormat('MMM d, h:mm a').format(meta.lastOpenedAt!.toLocal())}';
      }
    }
    String updated = '';
    if (meta?.updatedAt != null) {
      updated = 'Updated ${DateFormat('MMM d, h:mm a').format(meta!.updatedAt!.toLocal())}';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        Text(
          'Write',
          style: GoogleFonts.epilogue(
            fontSize: 28,
            fontWeight: FontWeight.w500,
            color: kPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'This message will be shown the next time their link is opened.',
          style: GoogleFonts.beVietnamPro(fontSize: 15, color: kOnSurfaceVariant),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _recipient,
          decoration: const InputDecoration(
            labelText: 'Recipient name (userId)',
            hintText: 'name',
            helperText: 'Must match the name they enter in the reader.',
          ),
          onSubmitted: (_) => _reload(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: _loading ? null : _reload, child: const Text('Refresh status')),
        ),
        Text(openLabel, style: GoogleFonts.beVietnamPro(color: kPrimary, fontWeight: FontWeight.w500)),
        const SizedBox(height: 16),
        TextField(
          controller: _body,
          maxLength: 1000,
          maxLines: 10,
          decoration: const InputDecoration(
            alignLabelWithHint: true,
            labelText: 'Letter',
            hintText: 'Write something special…',
            filled: true,
            fillColor: kSurfaceLowest,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _gif,
          decoration: const InputDecoration(
            labelText: 'GIF link (optional)',
            hintText: 'https://media.giphy.com/...gif',
            helperText: 'Paste a direct image URL. It appears under the letter.',
            filled: true,
            fillColor: kSurfaceLowest,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: kSecondaryContainer,
                  foregroundColor: kOnSecondaryContainer,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: Text(_saving ? 'SAVING…' : 'SAVE MESSAGE'),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => context.push(
                '/preview',
                extra: LetterDraft(
                  body: _body.text,
                  gifUrl: normalizeGifUrl(_gif.text),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                shape: const StadiumBorder(),
              ),
              child: const Text('PREVIEW'),
            ),
          ],
        ),
        if (updated.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(updated, style: GoogleFonts.beVietnamPro(color: kOutline, fontSize: 13)),
        ],
        if (_status != null) ...[
          const SizedBox(height: 12),
          Text(_status!, style: const TextStyle(color: Color(0xFF166534))),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: kError)),
        ],
      ],
    );
  }
}
