import '../../../core/l10n/issuance_copy.dart';
import '../../../core/time/manila_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../issuance/domain/issuance_status.dart';
import '../domain/notice_params.dart';
import '../domain/notification_repository.dart';

/// A notice's title and body as its row shows them.
typedef NoticeWords = ({String title, String body});

/// What [notice] says, in the resident's language (TV-20, owner decision).
///
/// The app words every notice key it knows from the key and its params, in
/// English or in everyday Taglish; status names stay English. A notice with
/// no key (written before the server gave keys), a key this build does not
/// know, or params it cannot word is shown with the title and body it was
/// sent with: never a half-worded sentence.
NoticeWords noticeWords(AppStrings s, ResidentNotification notice) =>
    _worded(s, notice.noticeKey, notice.params) ??
    (title: notice.title, body: notice.body);

/// The words a row shows, as one text for the inbox search.
String noticeShownText(AppStrings s, ResidentNotification notice) {
  final NoticeWords words = noticeWords(s, notice);
  return '${words.title}\n${words.body}';
}

NoticeWords? _worded(AppStrings s, String? key, NoticeParams p) {
  if (key == null) return null;
  final List<String> parts = key.split('.');
  return switch (parts.first) {
    'message' => _message(s, key),
    'verification' => _verification(s, key),
    'document-request' when parts.length == 2 => _document(s, parts[1], p),
    'event' => _event(s, key, p),
    'sector' => _sector(s, key, p),
    'tulong' when parts.length == 2 => _tulong(s, parts[1], p),
    'record' => _record(s, key, p),
    _ => null,
  };
}

NoticeWords? _message(AppStrings s, String key) => switch (key) {
  'message.received' => (
    title: s.noticeMessageReceivedTitle,
    body: s.noticeMessageReceivedBody,
  ),
  'message.office-received' => (
    title: s.noticeMessageOfficeTitle,
    body: s.noticeMessageOfficeBody,
  ),
  _ => null,
};

NoticeWords? _verification(AppStrings s, String key) {
  final String? body = switch (key) {
    'verification.approved' => s.noticeVerificationApprovedBody,
    'verification.rejected' => s.noticeVerificationRejectedBody,
    'verification.verified-in-person' => s.noticeVerificationInPersonBody,
    _ => null,
  };
  return body == null ? null : (title: s.noticeVerificationTitle, body: body);
}

NoticeWords? _document(AppStrings s, String status, NoticeParams p) {
  final String? ref = p.reference;
  if (ref == null) return null;
  final String? body = switch (status) {
    'under-review' => s.noticeDocumentUnderReview(ref),
    // Shown as "Returned" (TD-24); a move may also say `returned`.
    'needs-info' || 'returned' => s.noticeDocumentReturned(ref),
    'approved' => s.noticeDocumentApproved(ref),
    'rejected' => s.noticeDocumentRejected(ref),
    'ready-for-pickup' => s.noticeDocumentReadyForPickup(ref),
    'released' => s.noticeDocumentReleased(ref),
    'submitted' => _documentNow(s, ref, IssuanceStatus.submitted),
    'cancelled' => _documentNow(s, ref, IssuanceStatus.cancelled),
    _ => null,
  };
  return body == null ? null : (title: s.noticeDocumentTitle, body: body);
}

/// "… is now cancelled.": the English status name, in small letters inside
/// an English sentence, as the server words it.
String _documentNow(AppStrings s, String ref, IssuanceStatus status) {
  final String name = issuanceStatusText(s, status);
  return s.noticeDocumentOther(
    ref,
    s.localeName.startsWith('en') ? name.toLowerCase() : name,
  );
}

NoticeWords? _event(AppStrings s, String key, NoticeParams p) {
  final String? title = p.eventTitle;
  if (title == null) return null;
  switch (key) {
    case 'event.cancelled':
      return (
        title: s.noticeEventCancelledTitle,
        body: s.noticeEventCancelledBody(title),
      );
    case 'event.registration.registered':
      return (
        title: s.noticeEventRegistrationTitle,
        body: s.noticeEventRegistered(title),
      );
    case 'event.registration.waitlisted':
      return (
        title: s.noticeEventRegistrationTitle,
        body: s.noticeEventWaitlisted(title),
      );
    case 'event.registration.cancelled':
      return (
        title: s.noticeEventRegistrationTitle,
        body: s.noticeEventRegistrationCancelled(title),
      );
    case 'event.changed':
      final String? body = _eventChanged(s, title, p);
      return body == null
          ? null
          : (title: s.noticeEventChangedTitle, body: body);
    case 'event.updated':
      final List<String> fields = <String>[];
      for (final String field in p.changed) {
        final String? words = _eventField(s, field);
        if (words == null) return null;
        fields.add(words);
      }
      if (fields.isEmpty) return null;
      return (
        title: s.noticeEventUpdatedTitle,
        body: s.noticeEventUpdatedBody(_list(s, fields), title),
      );
  }
  return null;
}

/// The old and the new date, time and venue, who may register now, fewer
/// places, and that her registration stands; never the officer's reason.
String? _eventChanged(AppStrings s, String title, NoticeParams p) {
  final List<String> lines = <String>[s.noticeEventChangedLead(title)];
  if (p.changed.contains('starts-at') || p.changed.contains('ends-at')) {
    final DateTime? starts = p.startsAt;
    final DateTime? before = p.previousStartsAt;
    if (starts == null || before == null) return null;
    lines.add(
      s.noticeEventChangedWhen(
        ManilaTime.formatRange(starts, p.endsAt),
        ManilaTime.formatRange(before, p.previousEndsAt),
      ),
    );
  }
  if (p.changed.contains('venue')) {
    final String? venue = p.venue;
    final String? before = p.previousVenue;
    if (venue == null || before == null) return null;
    lines.add(
      venue == before
          ? s.noticeEventVenueCorrected(venue)
          : s.noticeEventVenueChanged(venue, before),
    );
  }
  if (p.changed.contains('eligibility')) {
    final String? open = switch (p.eligibility) {
      'verified-residents' => s.noticeEventOpenToVerified,
      'app-accounts' => s.noticeEventOpenToApp,
      _ => null,
    };
    if (open == null) return null;
    lines.add(open);
  }
  if (p.capacityCut) lines.add(s.noticeEventFewerPlaces);
  lines.add(s.noticeEventStillStands);
  return lines.join(' ');
}

String? _eventField(AppStrings s, String field) => switch (field) {
  'title' => s.noticeEventFieldTitle,
  'summary' => s.noticeEventFieldSummary,
  'details' => s.noticeEventFieldDetails,
  'category' => s.noticeEventFieldCategory,
  'cover' => s.noticeEventFieldCover,
  'starts-at' => s.noticeEventFieldStartsAt,
  'ends-at' => s.noticeEventFieldEndsAt,
  'venue' => s.noticeEventFieldVenue,
  'contact' => s.noticeEventFieldContact,
  'registration-window' => s.noticeEventFieldRegistrationWindow,
  'capacity' => s.noticeEventFieldCapacity,
  'safe-limit' => s.noticeEventFieldSafeLimit,
  'waitlist' => s.noticeEventFieldWaitlist,
  'eligibility' => s.noticeEventFieldEligibility,
  'gives-out-benefit' => s.noticeEventFieldGivesOutBenefit,
  'participation-note' => s.noticeEventFieldParticipationNote,
  'reminders' => s.noticeEventFieldReminders,
  _ => null,
};

NoticeWords? _sector(AppStrings s, String key, NoticeParams p) {
  final String? sector = switch (p.sector) {
    'senior-citizen' => s.noticeSectorSenior,
    'pwd' => s.noticeSectorPwd,
    'solo-parent' => s.noticeSectorSoloParent,
    _ => null,
  };
  if (sector == null) return null;
  return switch (key) {
    'sector.recorded' => (
      title: s.noticeSectorRecordedTitle,
      body: s.noticeSectorRecordedBody(sector),
    ),
    'sector.returned' => (
      title: s.noticeSectorReturnedTitle,
      body: s.noticeSectorReturnedBody(sector),
    ),
    _ => null,
  };
}

NoticeWords? _tulong(AppStrings s, String what, NoticeParams p) {
  final String? ref = p.reference;
  if (ref == null) return null;
  switch (what) {
    case 'received':
      return (
        title: s.noticeTulongReceivedTitle,
        body: s.noticeTulongReceivedBody(ref),
      );
    case 'returned-contact':
      return (
        title: s.noticeTulongReturnedContactTitle,
        body: s.noticeTulongReturnedContactBody(ref),
      );
    case 'returned-documents':
      final List<String> documents = <String>[
        ...p.documentsNeeded,
        for (final String document in p.documentsToReplace)
          s.noticeTulongNewCopy(document),
      ];
      if (documents.isEmpty) return null;
      return (
        title: s.noticeTulongReturnedDocumentsTitle,
        body: s.noticeTulongReturnedDocumentsBody(ref, documents.join('; ')),
      );
    case 'approved':
      final String? program = p.program;
      return (
        title: s.noticeTulongApprovedTitle,
        body: program == null
            ? s.noticeTulongApprovedBody(ref)
            : s.noticeTulongApprovedForBody(ref, program),
      );
    case 'payout-postponed':
      return (
        title: s.noticeTulongPayoutPostponedTitle,
        body: s.noticeTulongPayoutPostponedBody(ref),
      );
    case 'payout-scheduled':
      final String? day = ManilaTime.formatIsoDay(p.payoutDate);
      if (day == null) return null;
      final String? venue = p.venue;
      return (
        title: s.noticeTulongPayoutScheduledTitle,
        body: venue == null
            ? s.noticeTulongPayoutOnBody(ref, day)
            : s.noticeTulongPayoutAtBody(ref, day, venue),
      );
    case 'released':
      final String? handedOver = ManilaTime.formatIsoDay(p.releasedOn);
      return (
        title: s.noticeTulongReleasedTitle,
        body: handedOver == null
            ? s.noticeTulongReleasedBody(ref)
            : s.noticeTulongReleasedOnBody(ref, handedOver),
      );
    case 'rejected':
      return (
        title: s.noticeTulongRejectedTitle,
        body: s.noticeTulongRejectedBody(ref),
      );
    case 'cancelled':
      return (
        title: s.noticeTulongCancelledTitle,
        body: s.noticeTulongCancelledBody(ref),
      );
    case 'expired':
      return (
        title: s.noticeTulongExpiredTitle,
        body: s.noticeTulongExpiredBody(ref),
      );
  }
  return null;
}

NoticeWords? _record(AppStrings s, String key, NoticeParams p) {
  switch (key) {
    case 'record.corrected':
      final String? details = _details(s, p.details);
      if (details == null) return null;
      return (
        title: s.noticeRecordTitle,
        body: s.noticeRecordCorrectedBody(details),
      );
    case 'record.linked':
      if (p.corrected.isEmpty) {
        return (title: s.noticeRecordTitle, body: s.noticeRecordLinkedBody);
      }
      final String? corrected = _details(s, p.corrected);
      if (corrected == null) return null;
      return (
        title: s.noticeRecordTitle,
        body:
            '${s.noticeRecordLinkedBody} '
            '${s.noticeRecordLinkedCorrected(corrected)}',
      );
    case 'record.unlinked':
      return (title: s.noticeRecordTitle, body: s.noticeRecordUnlinkedBody);
  }
  return null;
}

/// "your name and birth date"; null when a detail is one this build does
/// not know, or there is none.
String? _details(AppStrings s, List<String> details) {
  final List<String> words = <String>[];
  for (final String detail in details) {
    final String? word = switch (detail) {
      'name' => s.noticeRecordName,
      'sex' => s.noticeRecordSex,
      'birth-date' => s.noticeRecordBirthDate,
      'barangay' => s.noticeRecordBarangay,
      _ => null,
    };
    if (word == null) return null;
    words.add(word);
  }
  if (words.isEmpty) return null;
  return s.noticeRecordYour(_list(s, words));
}

/// "a, b and c" (Filipino "a, b at c").
String _list(AppStrings s, List<String> words) => switch (words.length) {
  0 => '',
  1 => words.single,
  _ => s.noticeListAnd(
    words.sublist(0, words.length - 1).join(', '),
    words.last,
  ),
};
