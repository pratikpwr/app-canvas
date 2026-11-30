import 'package:flutter/material.dart';

import 'package:app/l10n/app_localizations.dart';

/// Settings tile for switching between system / light / dark themes.
class ThemeModeTile extends StatelessWidget {
  const ThemeModeTile({
    required this.currentMode,
    required this.onChanged,
    super.key,
  });

  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            l10n.theme,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        RadioGroup<ThemeMode>(
          groupValue: currentMode,
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          child: Column(
            children: ThemeMode.values
                .map(
                  (mode) => RadioListTile<ThemeMode>(
                    title: Text(_label(mode, l10n)),
                    value: mode,
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  String _label(ThemeMode mode, AppLocalizations l10n) => switch (mode) {
        ThemeMode.system => l10n.themeSystem,
        ThemeMode.light => l10n.themeLight,
        ThemeMode.dark => l10n.themeDark,
      };
}
