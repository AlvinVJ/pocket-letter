import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pocket_letter_reader/letter_gif.dart';
import 'package:pocket_letter_reader/letter_store.dart';
import 'package:pocket_letter_reader/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LetterView extends StatefulWidget {
  const LetterView({
    super.key,
    required this.userId,
    required this.onReturn,
  });

  final String userId;
  final VoidCallback onReturn;

  @override
  State<LetterView> createState() => _LetterViewState();
}

class _LetterViewState extends State<LetterView> {
  final _store = LetterStore();
  late Future<_LoadResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_LoadResult> _load() async {
    try {
      final letter = await _store.getLetter(widget.userId);
      if (letter.hasMessage) {
        await _maybeRecordOpen(letter);
      }
      return _LoadResult.ok(letter);
    } on LetterMissingException {
      return _LoadResult.missing();
    } catch (err) {
      debugPrint('Pocket Letter load failed: $err');
      return _LoadResult.error('Could not reach the letter.');
    }
  }

  Future<void> _maybeRecordOpen(Letter letter) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'pl_opened:${letter.id}:${letter.messageId}';
    if (prefs.getBool(key) == true) return;
    try {
      await _store.recordOpen(widget.userId, letter.messageId!);
      await prefs.setBool(key, true);
    } catch (err) {
      // Open tracking is best-effort.
      debugPrint('Pocket Letter open write failed: $err');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBackground,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 72, 0, 48),
              child: Center(
                child: FutureBuilder<_LoadResult>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: CircularProgressIndicator(color: kPrimary),
                      );
                    }
                    final result = snapshot.data!;
                    if (result.missing) {
                      return const _StatusCopy(
                        title: 'No letter here',
                        body: 'There isn’t a drop for this name yet.',
                      );
                    }
                    if (result.error != null) {
                      return _StatusCopy(title: 'Quiet for now', body: result.error!);
                    }
                    final letter = result.letter!;
                    if (!letter.hasMessage) {
                      return const _StatusCopy(
                        title: 'Waiting',
                        body: 'A letter will appear here when one is sent.',
                      );
                    }
                    return _LetterWithComment(
                      userId: widget.userId,
                      letter: letter,
                      store: _store,
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ColoredBox(
              color: kBackground,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: widget.onReturn,
                        icon: const Icon(Icons.arrow_back, color: kPrimary),
                        label: Text(
                          'RETURN',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w500,
                            color: kPrimary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.favorite, color: kPrimary, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Private Letter',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 14,
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w500,
                          color: kOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadResult {
  _LoadResult._({this.letter, this.missing = false, this.error});
  factory _LoadResult.ok(Letter letter) => _LoadResult._(letter: letter);
  factory _LoadResult.missing() => _LoadResult._(missing: true);
  factory _LoadResult.error(String message) => _LoadResult._(error: message);

  final Letter? letter;
  final bool missing;
  final String? error;
}

class _LetterWithComment extends StatefulWidget {
  const _LetterWithComment({
    required this.userId,
    required this.letter,
    required this.store,
  });

  final String userId;
  final Letter letter;
  final LetterStore store;

  @override
  State<_LetterWithComment> createState() => _LetterWithCommentState();
}

class _LetterWithCommentState extends State<_LetterWithComment> {
  final _controller = TextEditingController();
  Comment? _latest;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadComment();
  }

  Future<void> _loadComment() async {
    final messageId = widget.letter.messageId;
    if (messageId == null) return;
    if (widget.letter.latestComment != null) {
      _latest = widget.letter.latestComment;
      _controller.text = _latest?.body ?? '';
    }
    try {
      final comment = await widget.store.latestComment(widget.userId, messageId);
      if (!mounted) return;
      setState(() {
        _latest = comment;
        _controller.text = comment?.body ?? '';
        _loading = false;
      });
    } catch (err) {
      debugPrint('Comment load failed: $err');
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_latest != null) _controller.text = _latest!.body;
      });
    }
  }

  Future<void> _submit() async {
    final messageId = widget.letter.messageId;
    if (messageId == null) return;
    final text = _controller.text.trim();
    if (text.isEmpty || text == _latest?.body) return;
    final wasUpdate = _latest != null;
    setState(() => _saving = true);
    try {
      await widget.store.submitComment(widget.userId, messageId, text);
      await _loadComment();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasUpdate ? 'Response updated.' : 'Response sent.',
            style: GoogleFonts.beVietnamPro(),
          ),
        ),
      );
    } catch (err) {
      debugPrint('Comment save failed: $err');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send your response.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasExisting = _latest != null && _latest!.body.isNotEmpty;
    return Column(
      children: [
        _PaperCard(letter: widget.letter),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Material(
              color: kSurfaceLowest,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      hasExisting ? 'Your response' : 'Reply softly',
                      style: GoogleFonts.epilogue(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasExisting
                          ? 'You can edit this if you want to......'
                          : 'Hehe, wanna respond back?.',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary),
                          ),
                        ),
                      )
                    else
                      TextField(
                        controller: _controller,
                        maxLines: 4,
                        maxLength: 1000,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          hintText: 'Write a response…',
                          hintStyle: GoogleFonts.beVietnamPro(color: kOutline),
                          filled: true,
                          fillColor: kBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: kOutlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: kOutlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 15,
                          color: kOnSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        onPressed: _saving || _loading ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          _saving
                              ? 'Sending…'
                              : hasExisting
                                  ? 'Update response'
                                  : 'Send response',
                          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({required this.letter});
  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final date = letter.createdAt ?? letter.updatedAt;
    final dateLabel = date == null
        ? ''
        : DateFormat('MMMM d, y').format(date.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 512),
        child: Material(
          color: kSurfaceLowest,
          elevation: 0,
          shadowColor: const Color(0x0A695B5B),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A695B5B),
                  blurRadius: 20,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: kPrimary.withValues(alpha: 0.2), size: 40),
                const SizedBox(height: 40),
                Text(
                  letter.body!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    height: 28 / 18,
                    fontStyle: FontStyle.italic,
                    color: kOnSurfaceVariant,
                  ),
                ),
                if (letter.gifUrl != null) ...[
                  const SizedBox(height: 28),
                  LetterGif(url: letter.gifUrl!),
                ],
                const SizedBox(height: 40),
                Divider(color: kOutlineVariant.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                if (dateLabel.isNotEmpty)
                  Text(
                    dateLabel.toUpperCase(),
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w500,
                      color: kOutline,
                    ),
                  ),
                const SizedBox(height: 8),
                Container(width: 32, height: 1, color: kOutlineVariant),
                const SizedBox(height: 8),
                Text(
                  'Sent from a sanctuary',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w500,
                    color: kPrimary.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCopy extends StatelessWidget {
  const _StatusCopy({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.epilogue(
              fontSize: 28,
              fontWeight: FontWeight.w500,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: GoogleFonts.beVietnamPro(fontSize: 16, color: kOnSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
