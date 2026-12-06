import 'package:flutter/material.dart';

import '../../core/design/design_tokens.dart';
import '../../l10n/app_localizations.dart';
import 'app_sheet.dart';

/// The suffix select of every name form (standards round, 6 Dec 2026):
/// None, Jr., Sr., II, III, IV, V, from the server's vocabulary.
///
/// Answers the suffix picked, `''` for None, or null when the sheet was
/// dismissed without a pick.
Future<String?> showSuffixPicker(
  BuildContext context, {
  required List<String> suffixes,
  required String selected,
}) {
  final AppStrings strings = AppStrings.of(context);
  return AppSheet.show<String>(
    context: context,
    title: strings.nameSuffixPickTitle,
    builder: (BuildContext sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PickerChoiceRow(
          rowKey: const ValueKey<String>('suffix-none'),
          label: strings.nameSuffixNone,
          selected: selected.trim().isEmpty,
          onTap: () => Navigator.of(sheet).pop(''),
        ),
        for (final String suffix in suffixes) ...<Widget>[
          const SizedBox(height: Spacing.xs),
          PickerChoiceRow(
            rowKey: ValueKey<String>('suffix-$suffix'),
            label: suffix,
            selected: suffix == selected.trim(),
            onTap: () => Navigator.of(sheet).pop(suffix),
          ),
        ],
      ],
    ),
  );
}

/// What the suffix field shows: the suffix, or "None".
String suffixShown(AppStrings strings, String suffix) =>
    suffix.trim().isEmpty ? strings.nameSuffixNone : suffix.trim();
