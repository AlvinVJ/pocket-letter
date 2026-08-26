import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pocket_letter_admin/session.dart';
import 'package:pocket_letter_admin/theme.dart';

class RecipientPicker extends StatelessWidget {
  const RecipientPicker({
    super.key,
    required this.session,
    required this.recipients,
    this.label = 'Recipient',
  });

  final RecipientSession session;
  final Future<List<String>> recipients;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: recipients,
      builder: (context, snapshot) {
        final ids = {
          ...?snapshot.data,
          if (session.userId.isNotEmpty) session.userId,
        }.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        if (ids.isEmpty) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: kSurfaceLowest,
            ),
            child: Text(
              snapshot.hasData ? 'No recipients yet' : 'Loading…',
              style: GoogleFonts.beVietnamPro(color: kOutline),
            ),
          );
        }
        final current = ids.contains(session.userId) ? session.userId : ids.first;
        if (session.userId.isEmpty && snapshot.hasData) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            session.setUserId(current);
          });
        }
        return InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: kSurfaceLowest,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: current,
              items: ids
                  .map(
                    (id) => DropdownMenuItem(
                      value: id,
                      child: Text(id, style: GoogleFonts.beVietnamPro()),
                    ),
                  )
                  .toList(),
              onChanged: snapshot.hasData
                  ? (value) {
                      if (value != null) session.setUserId(value);
                    }
                  : null,
            ),
          ),
        );
      },
    );
  }
}
