import 'package:flutter/material.dart';
import 'package:pocket_letter_reader/theme.dart';

class LetterGif extends StatelessWidget {
  const LetterGif({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 320),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const SizedBox(
              height: 160,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stack) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Could not load the GIF.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kOutline, fontSize: 13),
              ),
            );
          },
        ),
      ),
    );
  }
}
