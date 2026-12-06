import 'package:flutter/foundation.dart';

/// The values a notice is worded from (TV-20): what the server sends beside
/// a notice's `key` so the app can say it in English or in Filipino.
///
/// It never holds an amount, an officer's reason, a staff name or a note: the
/// server leaves those out. A notice written before the server gave keys has
/// none of these, and is shown with the title and body it was sent with.
@immutable
class NoticeParams {
  const NoticeParams({
    this.reference,
    this.status,
    this.program,
    this.payoutDate,
    this.releasedOn,
    this.venue,
    this.documentsNeeded = const <String>[],
    this.documentsToReplace = const <String>[],
    this.sector,
    this.eventTitle,
    this.changed = const <String>[],
    this.capacityCut = false,
    this.startsAt,
    this.endsAt,
    this.previousStartsAt,
    this.previousEndsAt,
    this.previousVenue,
    this.eligibility,
    this.details = const <String>[],
    this.corrected = const <String>[],
  });

  static const NoticeParams none = NoticeParams();

  /// The request's reference number (DR-…, TUL-…), as the office shows it.
  final String? reference;

  /// A status key (`ready-for-pickup`, `waitlisted`), never its words.
  final String? status;

  /// The Tulong program's name.
  final String? program;

  /// ISO days (`2026-12-06`): the payout's day and the hand-over's day.
  final String? payoutDate;
  final String? releasedOn;

  /// Where the payout or the event is.
  final String? venue;

  /// Documents by their labels: ones never sent, and ones to send again.
  final List<String> documentsNeeded;
  final List<String> documentsToReplace;

  /// A sector key: `senior-citizen`, `pwd`, `solo-parent`.
  final String? sector;

  final String? eventTitle;

  /// The fields an event correction moved (`starts-at`, `venue`, …).
  final List<String> changed;

  /// The office cut the number of places.
  final bool capacityCut;

  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? previousStartsAt;
  final DateTime? previousEndsAt;
  final String? previousVenue;

  /// Who may register: `verified-residents` or `app-accounts`.
  final String? eligibility;

  /// Record details corrected (`name`, `sex`, `birth-date`, `barangay`).
  final List<String> details;
  final List<String> corrected;

  /// Redacted: a reference, a program or an event names what she applied for.
  @override
  String toString() => 'NoticeParams(…)';
}
