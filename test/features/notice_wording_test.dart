import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taytay_resident/core/api/api_client.dart';
import 'package:taytay_resident/core/api/api_transport.dart';
import 'package:taytay_resident/core/config/app_config.dart';
import 'package:taytay_resident/core/result/result.dart';
import 'package:taytay_resident/features/notifications/data/notification_api_repository.dart';
import 'package:taytay_resident/features/notifications/domain/notice_params.dart';
import 'package:taytay_resident/features/notifications/domain/notification_filter.dart';
import 'package:taytay_resident/features/notifications/domain/notification_repository.dart';
import 'package:taytay_resident/features/notifications/presentation/notice_wording.dart';
import 'package:taytay_resident/l10n/app_localizations.dart';

// TV-20 (owner decision): the app words every notice from its key and params,
// in English and in everyday Taglish; status names stay English; a notice with
// no key, or one it cannot word, shows what the server sent.

final AppStrings en = lookupAppStrings(const Locale('en'));
final AppStrings fil = lookupAppStrings(const Locale('fil'));

ResidentNotification _notice(
  String? key, [
  NoticeParams params = NoticeParams.none,
]) => ResidentNotification(
  id: 'n-1',
  title: 'Sent title',
  body: 'Sent body.',
  sentAt: DateTime.utc(2026, 12, 6, 1),
  readAt: null,
  noticeKey: key,
  params: params,
);

class _Always implements ApiTransport {
  _Always(this.rows);

  final List<Object?> rows;

  @override
  Future<Result<ApiHttpResponse>> send(ApiRequest request) async =>
      Ok<ApiHttpResponse>(
        ApiHttpResponse(
          statusCode: 200,
          body: jsonEncode(<String, Object?>{
            'data': rows,
            'meta': <String, Object?>{'request_id': 'req-ok'},
          }),
          headers: const <String, String>{'x-request-id': 'req-ok'},
        ),
      );
}

Future<ResidentNotification> _decoded(Map<String, Object?> row) async =>
    (await NotificationApiRepository(
      apiClient: ApiClient(
        config: AppConfig.from(
          rawEnvironment: 'dev',
          rawApiBaseUrl: 'https://example.test/api/v1',
          isReleaseBuild: false,
        ),
        transport: _Always(<Object?>[row]),
        accessTokenProvider: () async => 'tok',
      ),
    ).listOwn()).valueOrNull!.items.single;

void main() {
  group('decoding key and params', () {
    test('reads the key and each param by its own type', () async {
      final ResidentNotification notice = await _decoded(<String, Object?>{
        'id': 'n-1',
        'type': 'assistance_request_updated',
        'title': 'Payout scheduled',
        'body':
            'Your payout for Tulong request TUL-2026-00001 is on Dec 8, 2026.',
        'key': 'tulong.payout-scheduled',
        'params': <String, Object?>{
          'reference': 'TUL-2026-00001',
          'payout_date': '2026-12-08',
          'venue': 'Covered court, Brgy. San Juan',
          'documents_needed': <Object?>['Barangay certificate', 3, ''],
          'capacity_cut': 'yes',
          'starts_at': '2026-12-08T01:00:00Z',
        },
        'read_at': null,
        'created_at': '2026-12-06T01:00:00Z',
      });
      expect(notice.noticeKey, 'tulong.payout-scheduled');
      expect(notice.params.reference, 'TUL-2026-00001');
      expect(notice.params.payoutDate, '2026-12-08');
      expect(notice.params.venue, 'Covered court, Brgy. San Juan');
      expect(notice.params.documentsNeeded, <String>['Barangay certificate']);
      expect(notice.params.capacityCut, isFalse);
      expect(notice.params.startsAt, DateTime.utc(2026, 12, 8, 1));
    });

    test('a notice from before keys has none', () async {
      final ResidentNotification notice = await _decoded(<String, Object?>{
        'id': 'n-2',
        'type': 'message_received',
        'title': 'New message',
        'body': 'You have a new message from an office.',
        'key': null,
        'params': <String, Object?>{},
        'read_at': null,
        'created_at': '2026-12-06T01:00:00Z',
      });
      expect(notice.noticeKey, isNull);
      expect(noticeWords(fil, notice).title, 'New message');
    });
  });

  group('English', () {
    test('a document request returned says Returned words (TD-24)', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'document-request.needs-info',
          const NoticeParams(reference: 'DR-2026-00012', status: 'needs-info'),
        ),
      );
      expect(words.title, 'Document request update');
      expect(
        words.body,
        'Your document request DR-2026-00012 was returned to you: the office '
        'needs more from you. Open it to read their message.',
      );
    });

    test('a payout gives the day in the one date shape and the venue', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'tulong.payout-scheduled',
          const NoticeParams(
            reference: 'TUL-2026-00001',
            payoutDate: '2026-12-08',
            venue: 'Covered court',
          ),
        ),
      );
      expect(words.title, 'Payout scheduled');
      expect(
        words.body,
        'Your payout for Tulong request TUL-2026-00001 is on Dec 8, 2026 at '
        'Covered court.',
      );
    });

    test('documents still needed and ones to send again', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'tulong.returned-documents',
          const NoticeParams(
            reference: 'TUL-2026-00002',
            documentsNeeded: <String>['Barangay certificate'],
            documentsToReplace: <String>['valid ID'],
          ),
        ),
      );
      expect(
        words.body,
        'Your Tulong request TUL-2026-00002 was returned to you because the '
        'MSWDO still needs: Barangay certificate; a new copy of the valid ID. '
        'Send them from this request in the app, or bring them to the MSWDO.',
      );
    });

    test('an event change gives the old and the new time and venue', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'event.changed',
          NoticeParams(
            eventTitle: 'Medical mission',
            changed: const <String>['starts-at', 'venue'],
            startsAt: DateTime.utc(2026, 12, 8, 1),
            endsAt: DateTime.utc(2026, 12, 8, 3),
            previousStartsAt: DateTime.utc(2026, 12, 7, 1),
            previousEndsAt: DateTime.utc(2026, 12, 7, 3),
            venue: 'Covered court',
            previousVenue: 'Town plaza',
            capacityCut: true,
          ),
        ),
      );
      expect(words.title, 'An event you registered for has changed');
      expect(
        words.body,
        '“Medical mission” has changed. It is now Dec 8, 2026, 9:00 AM – '
        '11:00 AM (it was Dec 7, 2026, 9:00 AM – 11:00 AM). The venue is now '
        'Covered court (it was Town plaza). The office reduced the number of '
        'places. Your registration still stands. If you can no longer go, you '
        'can give up your place in the app.',
      );
    });

    test('an event update lists what changed', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'event.updated',
          const NoticeParams(
            eventTitle: 'Medical mission',
            changed: <String>['title', 'cover', 'reminders'],
          ),
        ),
      );
      expect(
        words.body,
        'The office updated the title, the cover image and what to bring for '
        '“Medical mission”. Open the event to read it. Your registration '
        'still stands.',
      );
    });

    test('record corrections name the details as hers', () {
      final NoticeWords words = noticeWords(
        en,
        _notice(
          'record.corrected',
          const NoticeParams(details: <String>['name', 'birth-date']),
        ),
      );
      expect(words.title, 'Your record at the MSWDO');
      expect(
        words.body,
        startsWith(
          'The MSWDO corrected your name and birth '
          'date on its record of you.',
        ),
      );
    });

    test('Tulong stays Tulong (TV-16)', () {
      final NoticeWords words = noticeWords(
        en,
        _notice('tulong.received', const NoticeParams(reference: 'TUL-1')),
      );
      expect(words.title, 'Tulong request received');
      expect(words.body, isNot(contains('ssistance')));
    });
  });

  group('Filipino', () {
    test('a Tulong request received is in everyday Taglish', () {
      final NoticeWords words = noticeWords(
        fil,
        _notice('tulong.received', const NoticeParams(reference: 'TUL-1')),
      );
      expect(words.title, 'Natanggap ang Tulong request');
      expect(
        words.body,
        startsWith(
          'Natanggap na ng MSWDO ang Tulong request '
          'mo na TUL-1.',
        ),
      );
    });

    test('status names stay English inside the sentence', () {
      final NoticeWords words = noticeWords(
        fil,
        _notice(
          'document-request.ready-for-pickup',
          const NoticeParams(reference: 'DR-1'),
        ),
      );
      expect(words.title, 'Update sa document request');
      expect(words.body, startsWith('Ready for pickup na ang document mo'));
    });

    test('a list of details joins with "at"', () {
      final NoticeWords words = noticeWords(
        fil,
        _notice(
          'record.corrected',
          const NoticeParams(details: <String>['name', 'sex', 'barangay']),
        ),
      );
      expect(words.body, contains('pangalan, sex at barangay mo'));
    });

    test('the date keeps its one shape', () {
      final NoticeWords words = noticeWords(
        fil,
        _notice(
          'tulong.released',
          const NoticeParams(reference: 'TUL-1', releasedOn: '2026-12-06'),
        ),
      );
      expect(words.title, 'Released na ang Tulong');
      expect(words.body, contains('noong Dec 6, 2026.'));
    });

    test('every known key has words that differ from the English', () {
      for (final (String key, NoticeParams params) in <(String, NoticeParams)>[
        ('message.received', NoticeParams.none),
        ('verification.approved', NoticeParams.none),
        ('event.cancelled', const NoticeParams(eventTitle: 'Fun run')),
        (
          'event.registration.waitlisted',
          const NoticeParams(eventTitle: 'Fun run'),
        ),
        ('sector.recorded', const NoticeParams(sector: 'solo-parent')),
        ('sector.returned', const NoticeParams(sector: 'pwd')),
        ('tulong.approved', const NoticeParams(reference: 'T-1')),
        ('tulong.payout-postponed', const NoticeParams(reference: 'T-1')),
        ('tulong.rejected', const NoticeParams(reference: 'T-1')),
        ('tulong.cancelled', const NoticeParams(reference: 'T-1')),
        ('tulong.expired', const NoticeParams(reference: 'T-1')),
        ('tulong.returned-contact', const NoticeParams(reference: 'T-1')),
        ('record.linked', NoticeParams.none),
        ('record.unlinked', NoticeParams.none),
      ]) {
        final NoticeWords english = noticeWords(en, _notice(key, params));
        final NoticeWords filipino = noticeWords(fil, _notice(key, params));
        expect(english.body, isNot('Sent body.'), reason: key);
        expect(filipino.body, isNot(english.body), reason: key);
      }
    });
  });

  group('falling back to what was sent', () {
    test('no key, an unknown key, or params it cannot word', () {
      for (final ResidentNotification notice in <ResidentNotification>[
        _notice(null),
        _notice('tulong.something-new', const NoticeParams(reference: 'T-1')),
        _notice('tulong.received'),
        _notice('sector.recorded', const NoticeParams(sector: 'farmer')),
        _notice(
          'event.updated',
          const NoticeParams(eventTitle: 'Fun run', changed: <String>['x']),
        ),
        _notice(
          'tulong.payout-scheduled',
          const NoticeParams(reference: 'T-1', payoutDate: 'soon'),
        ),
      ]) {
        final NoticeWords words = noticeWords(fil, notice);
        expect(words.title, 'Sent title', reason: notice.noticeKey);
        expect(words.body, 'Sent body.', reason: notice.noticeKey);
      }
    });
  });

  test('the inbox search finds the words a row shows', () {
    final ResidentNotification notice = _notice(
      'tulong.received',
      const NoticeParams(reference: 'TUL-1'),
    );
    const NotificationFilter filter = NotificationFilter(words: 'natanggap');
    expect(
      filterNotifications(
        <ResidentNotification>[notice],
        filter,
        now: DateTime.utc(2026, 12, 6, 2),
      ),
      isEmpty,
    );
    expect(
      filterNotifications(
        <ResidentNotification>[notice],
        filter,
        now: DateTime.utc(2026, 12, 6, 2),
        shown: (ResidentNotification n) => noticeShownText(fil, n),
      ),
      hasLength(1),
    );
  });
}
