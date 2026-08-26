import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_reader/letter_store.dart';
import 'package:pocket_letter_reader/theme.dart';

class NameGate extends StatefulWidget {
  const NameGate({super.key, required this.onEnter});

  final void Function(String userId) onEnter;

  @override
  State<NameGate> createState() => _NameGateState();
}

class _NameGateState extends State<NameGate> {
  final _controller = TextEditingController();
  final _store = LetterStore();
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final userId = nameToUserId(_controller.text);
    if (userId.isEmpty) {
      setState(() => _error = 'Enter a name to continue.');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final exists = await _store.dropExists(userId);
      if (!mounted) return;
      if (!exists) {
        setState(() {
          _checking = false;
          _error = 'No letter is waiting for that name.';
        });
        return;
      }
      widget.onEnter(userId);
    } catch (err) {
      debugPrint('Name check failed: $err');
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = 'Could not check that name. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBackground,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: kPrimary.withValues(alpha: 0.3), size: 36),
                const SizedBox(height: 40),
                Text(
                  "What's your name?",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontSize: 36,
                    height: 44 / 36,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.72,
                    color: kPrimary,
                  ),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _controller,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    height: 28 / 18,
                    color: kOnSurface,
                  ),
                  cursorColor: kPrimary,
                  decoration: InputDecoration(
                    hintText: 'Your name...',
                    hintStyle: GoogleFonts.beVietnamPro(
                      fontSize: 18,
                      color: kOnSurface.withValues(alpha: 0.3),
                    ),
                    border: const UnderlineInputBorder(
                      borderSide: BorderSide(color: kOutlineVariant),
                    ),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: kOutlineVariant),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: kPrimary),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: kError, fontSize: 13)),
                ],
                const SizedBox(height: 40),
                FilledButton(
                  onPressed: _checking ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: kSecondaryContainer,
                    foregroundColor: kOnSecondaryContainer,
                    padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 12),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: _checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: kOnSecondaryContainer,
                          ),
                        )
                      : Text(
                          'ENTER SANCTUARY',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
                const SizedBox(height: 64),
                Text(
                  'Sent from a sanctuary',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w500,
                    color: kPrimary.withValues(alpha: 0.4),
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
