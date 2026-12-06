/// Philippine mobile numbers, the standard way (standards round, 6 Dec 2026).
///
/// The server stores a mobile as `09XXXXXXXXX` and accepts it typed any way:
/// `+63 917 123 4567`, `63917…`, `0917-123-4567`, or the bare ten digits. So
/// the app **sends what the resident typed** and lets the server write it; it
/// reads a number only to say early that it is not a mobile, to compare two
/// numbers, and to show one as "0917 123 4567".
abstract final class PhilippineMobile {
  /// The `09XXXXXXXXX` form of [typed], or null when it does not read as a
  /// Philippine mobile.
  static String? normalise(String? typed) {
    final String raw = (typed ?? '').trim();
    if (raw.isEmpty) return null;
    // Separators only: spaces, dashes, dots, brackets, and one leading plus.
    if (!RegExp(r'^\+?[0-9\s\-().]+$').hasMatch(raw)) return null;
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final String ten = switch (digits.length) {
      12 when digits.startsWith('639') => digits.substring(2),
      11 when digits.startsWith('09') => digits.substring(1),
      10 when digits.startsWith('9') => digits,
      _ => '',
    };
    return ten.isEmpty ? null : '0$ten';
  }

  /// Whether [typed] reads as a Philippine mobile.
  static bool reads(String? typed) => normalise(typed) != null;

  /// Whether two numbers are the same mobile, however each was typed.
  static bool same(String? a, String? b) {
    final String? x = normalise(a);
    return x != null && x == normalise(b);
  }

  /// "0917 123 4567"; a value that is not a mobile (a landline, an old
  /// record) is shown as it came, and nothing as "—".
  static String display(String? value) {
    final String? mobile = normalise(value);
    if (mobile == null) {
      final String raw = (value ?? '').trim();
      return raw.isEmpty ? '—' : raw;
    }
    return '${mobile.substring(0, 4)} ${mobile.substring(4, 7)} '
        '${mobile.substring(7)}';
  }
}
