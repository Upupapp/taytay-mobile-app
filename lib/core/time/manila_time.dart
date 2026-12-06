/// Dates and times in the only timezone this app has to be right about.
///
/// ---
///
/// ## Why a fixed offset and not a timezone database
///
/// The Philippines observes **UTC+08:00 all year**. It has had no daylight
/// saving since 1978, and the offset has not changed since. So Manila wall time
/// is UTC plus eight hours, always — a rule that fits in one constant and cannot
/// drift, where a tz database is 400KB of install size, a dependency to keep
/// current, and a source of bugs when it is not.
///
/// If the Philippines ever reintroduces DST, [offset] is the single line that
/// changes, and every date in the app moves with it.
///
/// ## Why not just use the device clock
///
/// Because a phone can be set to any timezone, and often is: a resident on a
/// handset bought abroad, one whose automatic timezone is off, or an OFW reading
/// a Taytay event schedule from Dubai. Rendering "7:00 PM" in their local time
/// for an event happening in Taytay is worse than useless — they will arrive on
/// the wrong day.
///
/// So every LGU date and time is rendered in **Manila** time and **says so**.
/// The label is not decoration; it is what makes the number unambiguous.
abstract final class ManilaTime {
  /// Philippine Standard Time. Fixed, no DST.
  static const Duration offset = Duration(hours: 8);

  /// Short label shown beside a time so the reader knows which clock it is.
  static const String label = 'PHT';

  /// Converts an instant to Manila wall time.
  ///
  /// Takes any [DateTime] — the server sends UTC, but a local one converts
  /// correctly too, because [DateTime.toUtc] normalises first.
  static DateTime of(DateTime instant) => instant.toUtc().add(offset);

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Language code of the app's Filipino mode. Dates read the same in it:
  /// the standard (6 Dec 2026) keeps English month names in Filipino text
  /// too, so a date never reads two ways.
  static const String filipinoLanguageCode = 'fil';

  /// A month's short English name, `1` to `12`.
  static String monthName(int month) => _months[month - 1];

  /// `Aug 5, 2026`: the one date shape on every screen (standards round,
  /// 6 Dec 2026).
  ///
  /// Written out rather than numeric: `05/08/2026` is the fifth of August to a
  /// Filipino reader and the eighth of May to an American one. [languageCode]
  /// is accepted for callers that pass the reader's language; the month name
  /// is English in both languages, as the standard says.
  static String formatDate(DateTime instant, {String languageCode = 'en'}) =>
      formatDay(of(instant));

  /// A calendar day already in Manila (a birth date, a payout day) as
  /// `Aug 5, 2026`, with no zone shift.
  static String formatDay(DateTime day) =>
      '${monthName(day.month)} ${day.day}, ${day.year}';

  /// `2026-08-05` read as a calendar day: `Aug 5, 2026`. Null when the text is
  /// not a day.
  static String? formatIsoDay(String? isoDay) {
    final DateTime? day = parseIsoDay(isoDay);
    return day == null ? null : formatDay(day);
  }

  /// `2026-08-05` (or a longer ISO stamp starting with one) as a calendar day,
  /// or null.
  static DateTime? parseIsoDay(String? isoDay) {
    final Match? match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})',
    ).firstMatch((isoDay ?? '').trim());
    if (match == null) return null;
    final int year = int.parse(match.group(1)!);
    final int month = int.parse(match.group(2)!);
    final int day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final DateTime parsed = DateTime.utc(year, month, day);
    if (parsed.month != month) return null;
    return parsed;
  }

  /// `7:00 PM`.
  ///
  /// 12-hour with AM/PM, no leading zero, which is how time is spoken and
  /// written in the Philippines, in both languages.
  static String formatTime(DateTime instant) {
    final manila = of(instant);
    final hour24 = manila.hour;
    final hour = switch (hour24) {
      0 => 12,
      final h when h > 12 => h - 12,
      final h => h,
    };
    final minute = manila.minute.toString().padLeft(2, '0');
    final meridiem = hour24 < 12 ? 'AM' : 'PM';
    return '$hour:$minute $meridiem';
  }

  /// `Aug 5, 2026, 7:00 PM`.
  static String formatDateTime(
    DateTime instant, {
    String languageCode = 'en',
  }) => '${formatDate(instant)}, ${formatTime(instant)}';

  /// A start and an end, collapsed when they fall on the same Manila day.
  ///
  /// `Aug 5, 2026, 7:00 PM – 9:00 PM` for one day;
  /// `Aug 5, 2026, 9:00 AM – Aug 7, 2026, 5:00 PM` over several days. An event
  /// that runs past midnight is exactly the case a collapsed range would
  /// misreport, so the day is repeated when it changes.
  static String formatRange(
    DateTime start,
    DateTime? end, {
    String languageCode = 'en',
  }) {
    if (end == null) return formatDateTime(start);
    if (isSameManilaDay(start, end)) {
      return '${formatDateTime(start)} – ${formatTime(end)}';
    }
    return '${formatDateTime(start)} – ${formatDateTime(end)}';
  }

  /// Whether two instants fall on the same Manila calendar day.
  static bool isSameManilaDay(DateTime a, DateTime b) {
    final DateTime x = of(a);
    final DateTime y = of(b);
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// Today's calendar day in Manila (a UTC midnight carrying that date),
  /// whatever zone the phone is set to.
  static DateTime today({DateTime? now}) {
    final DateTime manila = of(now ?? DateTime.now());
    return DateTime.utc(manila.year, manila.month, manila.day);
  }

  /// Today in Manila as `2026-08-05`.
  static String todayIso({DateTime? now}) {
    final DateTime day = today(now: now);
    return '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
  }

  /// How long ago [instant] was, in the standard's steps: just now, minutes,
  /// hours, yesterday, then the date. The words are the reader's language's
  /// (`timeAgo` in `core/l10n/core_copy.dart`).
  static TimeAgo timeAgo(DateTime instant, {DateTime? now}) {
    final DateTime clock = (now ?? DateTime.now()).toUtc();
    final Duration gap = clock.difference(instant.toUtc());
    if (gap < const Duration(minutes: 1)) return const TimeAgo.justNow();
    if (gap < const Duration(hours: 1)) {
      return TimeAgo.minutes(gap.inMinutes);
    }
    if (gap < const Duration(hours: 24)) return TimeAgo.hours(gap.inHours);
    final DateTime yesterday = today(
      now: clock,
    ).subtract(const Duration(days: 1));
    final DateTime day = today(now: instant);
    if (day == yesterday) return const TimeAgo.yesterday();
    return TimeAgo.date(formatDate(instant));
  }

  /// Whether [instant] is in the past relative to [now].
  ///
  /// Both are compared as instants, so the caller does not have to think about
  /// which clock either one is in.
  static bool isPast(DateTime instant, {DateTime? now}) =>
      instant.toUtc().isBefore((now ?? DateTime.now()).toUtc());
}

/// Which step of the time-ago scale an instant is on, and its count.
final class TimeAgo {
  const TimeAgo.justNow() : kind = TimeAgoKind.justNow, count = 0, date = '';
  const TimeAgo.minutes(this.count) : kind = TimeAgoKind.minutes, date = '';
  const TimeAgo.hours(this.count) : kind = TimeAgoKind.hours, date = '';
  const TimeAgo.yesterday()
    : kind = TimeAgoKind.yesterday,
      count = 0,
      date = '';
  const TimeAgo.date(this.date) : kind = TimeAgoKind.date, count = 0;

  final TimeAgoKind kind;
  final int count;

  /// `Aug 5, 2026` for [TimeAgoKind.date]; empty otherwise.
  final String date;
}

/// The steps of the time-ago scale.
enum TimeAgoKind { justNow, minutes, hours, yesterday, date }
