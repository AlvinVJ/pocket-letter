import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/letter_gif.dart';
import 'package:pocket_letter_admin/theme.dart';

class PreviewScreen extends StatelessWidget {
  const PreviewScreen({super.key, required this.draft});

  final LetterDraft draft;

  @override
  Widget build(BuildContext context) {
    final body = draft.body?.trim() ?? '';
    final gifUrl = draft.gifUrl;
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        foregroundColor: kPrimary,
        title: Text('Preview', style: GoogleFonts.epilogue(color: kPrimary)),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Material(
              color: kSurfaceLowest,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, color: kPrimary.withValues(alpha: 0.2), size: 40),
                    const SizedBox(height: 32),
                    Text(
                      body.isEmpty ? '(empty draft)' : body,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 18,
                        height: 28 / 18,
                        fontStyle: FontStyle.italic,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                    if (gifUrl != null) ...[
                      const SizedBox(height: 28),
                      LetterGif(url: gifUrl),
                    ],
                    const SizedBox(height: 32),
                    Text(
                      'Sent from a sanctuary',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 14,
                        letterSpacing: 0.7,
                        color: kPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
