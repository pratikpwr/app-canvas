import 'package:flutter/material.dart';

import 'package:app/l10n/app_localizations.dart';

/// Settings tile for switching the app locale.
class LocaleTile extends StatelessWidget {
  const LocaleTile({
    required this.currentLocale,
    required this.onChanged,
    super.key,
  });

  final Locale currentLocale;
  final ValueChanged<Locale> onChanged;

  static const _supportedLocales = [
    (Locale('en'), 'English'),
    (Locale('hi'), 'हिन्दी'),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            l10n.language,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        RadioGroup<Locale>(
          groupValue: currentLocale,
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          child: Column(
            children: _supportedLocales
                .map(
                  ((Locale, String) e) =>
                      RadioListTile<Locale>(title: Text(e.$2), value: e.$1),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
