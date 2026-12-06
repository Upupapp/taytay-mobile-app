/// One way to write an address line (standards round, 6 Dec 2026).
///
/// The account's address holds the house number and street only; the purok
/// and the barangay are their own fields. A screen builds the full line from
/// the parts here, small to large: "12 Rizal Ave, Purok 3, Brgy. Dolores"
/// (with [withTown], ", Taytay, Rizal" after). Nothing built here is ever sent
/// back as the street.
String addressLine({
  String street = '',
  String purok = '',
  String barangayName = '',
  bool withTown = false,
}) {
  final String barangay = barangayName.trim();
  final List<String> parts = <String>[
    street.trim(),
    purokShown(purok),
    if (barangay.isNotEmpty) 'Brgy. $barangay',
  ].where((String part) => part.isNotEmpty).toList();
  if (withTown && parts.isNotEmpty) parts.add('Taytay, Rizal');
  return parts.join(', ');
}

/// A purok as a line shows it: "3" is "Purok 3", and one already written
/// "Purok 3", "Prk. 3" or "Sitio Uno" is kept as typed, so a line never reads
/// "Purok Purok 3".
String purokShown(String purok) {
  final String value = purok.trim();
  if (value.isEmpty) return '';
  if (RegExp(
    r'^(purok|prk\.?|sitio)\b',
    caseSensitive: false,
  ).hasMatch(value)) {
    return value;
  }
  return 'Purok $value';
}
