import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_admin/letter_admin.dart';
import 'package:pocket_letter_admin/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String? _error;
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signInWithGoogle();
    } catch (err) {
      setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Pocket Letter',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.epilogue(
                    fontSize: 36,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.72,
                    color: kPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Leave a message waiting for someone special.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    fontStyle: FontStyle.italic,
                    color: kOnSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 40),
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  style: FilledButton.styleFrom(
                    backgroundColor: kSurfaceLowest,
                    foregroundColor: kOnSurfaceVariant,
                    side: const BorderSide(color: kOutlineVariant),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _busy ? 'Signing in…' : 'CONTINUE WITH GOOGLE',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: kError)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
