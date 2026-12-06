import 'package:flutter/foundation.dart' show immutable;

/// A person's name in its four parts (standards round, 6 Dec 2026).
///
/// The server keeps names as first, middle (optional), last and suffix
/// (optional), and writes every shape a screen shows: `name` is the display
/// form "Juan S. Dela Cruz Jr.", `name_sort` the sorted one. **This app never
/// splits a name**: a one-box name is the server's to split, and when it could
/// not split one for certain it says so (`name_parts_unsure`) and the app asks
/// the resident for the parts. Joining parts for a greeting or a stand-in is
/// fine; taking a string apart is not.
@immutable
class PersonNameParts {
  const PersonNameParts({
    this.first = '',
    this.middle = '',
    this.last = '',
    this.suffix = '',
  });

  final String first;

  /// Optional. Empty is none.
  final String middle;
  final String last;

  /// Optional, one of [nameSuffixes]. Empty is none.
  final String suffix;

  /// Whether the two parts every form requires are there.
  bool get isComplete => first.trim().isNotEmpty && last.trim().isNotEmpty;

  bool get isEmpty =>
      first.trim().isEmpty &&
      middle.trim().isEmpty &&
      last.trim().isEmpty &&
      suffix.trim().isEmpty;

  /// The display form, "Juan S. Dela Cruz Jr.": first name, middle initial,
  /// last name, suffix. Used only while the server's own `name` is not to
  /// hand (a form's preview); a screen shows the server's.
  String get display {
    final String initial = middle.trim().isEmpty
        ? ''
        : '${middle.trim().substring(0, 1).toUpperCase()}.';
    return <String>[
      first.trim(),
      initial,
      last.trim(),
      suffix.trim(),
    ].where((String part) => part.isNotEmpty).join(' ');
  }

  PersonNameParts trimmed() => PersonNameParts(
    first: _collapse(first),
    middle: _collapse(middle),
    last: _collapse(last),
    suffix: suffix.trim(),
  );

  static String _collapse(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  @override
  bool operator ==(Object other) =>
      other is PersonNameParts &&
      other.first == first &&
      other.middle == middle &&
      other.last == last &&
      other.suffix == suffix;

  @override
  int get hashCode => Object.hash(first, middle, last, suffix);

  /// Redacted: a name is personal data.
  @override
  String toString() => 'PersonNameParts(redacted)';
}

/// The suffix select (standard: None, Jr., Sr., II, III, IV, V). The server's
/// vocabulary (`name_suffix`) is the source; this is the stand-in until it is
/// read, and the list it publishes today.
const List<String> nameSuffixes = <String>[
  'Jr.',
  'Sr.',
  'II',
  'III',
  'IV',
  'V',
];

/// The first name, for a greeting: the server's `first_name` when it sent
/// one, else the first word of the display name (a greeting is not a split:
/// nothing is stored from it).
String? greetingName({String? firstName, String? displayName}) {
  final String first = (firstName ?? '').trim();
  if (first.isNotEmpty) return first;
  final String name = (displayName ?? '').trim();
  if (name.isEmpty) return null;
  final int space = name.indexOf(' ');
  return space < 0 ? name : name.substring(0, space);
}
