import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/session.dart';
import 'package:pocket_letter_admin/theme.dart';
import 'package:pocket_letter_admin/widgets/recipient_picker.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.session});

  final RecipientSession session;

  static const readerBase = String.fromEnvironment(
    'LETTER_PUBLIC_BASE_URL',
    defaultValue: 'https://pocket-letter.web.app',
  );

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _store = LetterAdmin();
  late Future<List<String>> _recipients;

  @override
  void initState() {
    super.initState();
    _recipients = _store.listRecipients();
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '—';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        Text(
          'Settings',
          style: GoogleFonts.epilogue(
            fontSize: 28,
            fontWeight: FontWeight.w500,
            color: kPrimary,
          ),
        ),
        const SizedBox(height: 20),
        Card(
          color: kSurfaceLowest,
          elevation: 0,
          child: ListTile(
            title: const Text('Connected email'),
            subtitle: Text(email),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: kSurfaceLowest,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) {
                final userId = widget.session.userId;
                final instructions =
                    'Open the reader at ${SettingsScreen.readerBase} '
                    'and enter this name: $userId';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How they open the letter',
                      style: GoogleFonts.epilogue(fontSize: 16, color: kPrimary),
                    ),
                    const SizedBox(height: 12),
                    RecipientPicker(
                      session: widget.session,
                      recipients: _recipients,
                      label: 'Send to',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      instructions,
                      style: GoogleFonts.beVietnamPro(color: kOnSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => _copy(instructions),
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy message'),
                        ),
                        TextButton.icon(
                          onPressed: () => _copy(userId),
                          icon: const Icon(Icons.badge_outlined),
                          label: const Text('Copy name'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () => signOutAdmin(),
          child: const Text('Logout', style: TextStyle(color: kError)),
        ),
      ],
    );
  }
}
