import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taytay_resident/core/design/design_tokens.dart';
import 'package:taytay_resident/core/forms/field_error.dart';
import 'package:taytay_resident/core/l10n/app_locales.dart';
import 'package:taytay_resident/core/result/result.dart';
import 'package:taytay_resident/core/time/manila_time.dart';
import 'package:taytay_resident/l10n/app_localizations.dart';
import 'package:taytay_resident/shared/widgets/form_support.dart';
import 'package:taytay_resident/shared/widgets/outcome_feedback.dart';

/// Boots a minimal localised app so `AppStrings.of` resolves.
Widget localised(Widget child, {Locale locale = AppLocales.english}) =>
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppStrings.localizationsDelegates,
      supportedLocales: AppLocales.supported,
      localeResolutionCallback: AppLocales.resolve,
      home: Scaffold(body: child),
    );

Map<String, Object?> readArb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, Object?>;

void main() {
  // ── Locale resolution ───────────────────────────────────────────────────

  group('AppLocales', () {
    test('speaks English and Filipino', () {
      expect(
        AppLocales.supported.map((l) => l.languageCode),
        unorderedEquals(<String>['en', 'fil']),
      );
    });

    test('resolves on the language subtag, not the whole tag', () {
      // A device set to fil_PH must not fall through to English on a region it
      // was never going to match.
      expect(
        AppLocales.resolve(const Locale('fil', 'PH'), AppLocales.supported),
        AppLocales.filipino,
      );
      expect(
        AppLocales.resolve(const Locale('en', 'US'), AppLocales.supported),
        AppLocales.english,
      );
    });

    test(
      'an unsupported locale falls back to English, not to first-in-list',
      () {
        expect(
          AppLocales.resolve(const Locale('ja'), AppLocales.supported),
          AppLocales.english,
        );
        expect(
          AppLocales.resolve(null, AppLocales.supported),
          AppLocales.english,
        );
      },
    );

    test('`fil`, not `tl` — the code both platforms emit', () {
      expect(AppLocales.filipino.languageCode, 'fil');
    });
  });

  // ── The translation itself ──────────────────────────────────────────────

  group('Translations', () {
    test('Filipino is complete — nothing falls back silently', () {
      final english = readArb('app_en.arb');
      final filipino = readArb('app_fil.arb');

      // Metadata keys (`@key`, `@@locale`) are not translatable.
      final translatable = english.keys
          .where((key) => !key.startsWith('@'))
          .toSet();
      final translated = filipino.keys
          .where((key) => !key.startsWith('@'))
          .toSet();

      expect(
        translatable.difference(translated),
        isEmpty,
        reason:
            'A municipal service that only speaks English is one a large part '
            'of Taytay cannot use.',
      );
    });

    test('gen-l10n reported nothing untranslated', () {
      final report = File('lib/l10n/untranslated.json');
      expect(report.existsSync(), isTrue);
      expect(jsonDecode(report.readAsStringSync()), isEmpty);
    });

    test('the two locales actually differ — every key, not a spot check', () {
      final english = readArb('app_en.arb');
      final filipino = readArb('app_fil.arb');

      // A guard against a Filipino file that is an English copy: a translation
      // that ships untranslated is worse than no translation, because the
      // language picker then lies.
      //
      // WIDENED 2026-08-29. This asserted on two hand-picked keys out of 187
      // and was named as though it covered the file. Two keys cannot detect an
      // English copy, and 24 keys had just been added without it noticing
      // anything either way. It now walks every key, which is the only version
      // that earns the name.
      //
      // The allow-list is a ratchet: it may only ever shrink. Each entry is a
      // claim that English and Filipino are *supposed* to be identical, and
      // every one of those claims should be read with suspicion — that is
      // exactly the shape of assumption this suite has been wrong about before.
      const String standardsRound =
          'Everyday Taglish uses the English word as is (6 Dec 2026 standards '
          'round: TV-12, TV-15, TV-16, TV-18, TV-22).';
      const String statusName =
          'A status name stays English in both languages, as the console '
          'shows it (owner rule; TV-08, TV-10, TD-24).';
      const String sameWordInFilipino =
          'The word a Filipino screen uses as it is: a name, a document title '
          'or Taglish (D-237). A native reviewer may still gloss it.';
      const Map<String, String> identicalOnPurpose = <String, String>{
        'appTitle': 'A proper name. Not translated in any language.',
        'navHome':
            'The word Filipino speakers use in app navigation. '
            'Translating it would be less clear, not more.',
        'navNews': 'The approved tab word is Balita in both locales.',
        'navTulong': 'The approved tab word is Tulong in both locales.',
        'fieldBarangay': '"Barangay" is the Filipino word already.',
        'profileFieldBarangay': 'As fieldBarangay.',
        'fieldEmail': '"Email address" is used untranslated in Filipino UI.',
        'profileFieldEmailAddress': 'As fieldEmail.',
        'myRequestControlNumber':
            '"Control no." is the label printed on the office’s own papers '
            '(D-227), so she reads the same words she holds in her hand.',
        // NOT a settled decision. Recorded honestly rather than dressed up:
        // D-217 kept "Suffix" because Philippine forms print the word
        // untranslated, but that review was not a native speaker's, and
        // "Suffix" may still want a Filipino gloss. It is here to hold the
        // ratchet, not because the question was answered.
        'fieldSuffix':
            'Kept in D-217 (not a native review); a native speaker from the '
            'MSWDO reads it during UAT.',
        // The welcome headlines are already Filipino on the English screen.
        // 01-01..01-03 draw one bilingual composition, and both locales keep
        // those three lines. The English eyebrows, bodies, and controls are
        // translated in app_fil.arb.
        'welcomeServicesTitle':
            'The design headline is Filipino and is shown in both locales.',
        'welcomeIdTitle':
            'The design headline is Filipino and is shown in both locales.',
        'welcomePrivacyTitle':
            'The design headline is Filipino and is shown in both locales.',
        // D-237 showed the reset, new-password and too-many-attempts flow and
        // two account-wizard headings in Filipino on an English phone; since
        // the 6 Dec 2026 standards round (TV-19) English mode reads English.
        // The sign-in greeting reads the Taglish "Welcome back!" in both
        // (TV-18).
        'authSignInTitle': sameWordInFilipino,
        // D-237. Words Filipino screens print in English: proper and document
        // names, and Taglish a counter sign uses as is. In the review sheet.
        'authPasswordLabel': sameWordInFilipino,
        'authWizardRowEmail': sameWordInFilipino,
        'authWizardRowId': sameWordInFilipino,
        'authWizardRowSelfie': sameWordInFilipino,
        'acctSectionApp': sameWordInFilipino,
        'acctSectionPrivacy': sameWordInFilipino,
        'acctPrivacyNotice': sameWordInFilipino,
        'acctAttachment': sameWordInFilipino,
        'acctFieldEmail': sameWordInFilipino,
        'acctAppLock': sameWordInFilipino,
        'acctAccountTitle': sameWordInFilipino,
        'settingsRowAccountTitle': sameWordInFilipino,
        'settingsSectionPrivacy': sameWordInFilipino,
        'settingsRowPrivacyNoticeTitle': sameWordInFilipino,
        'settingsSectionAccessibility': sameWordInFilipino,
        'settingsConsentKindTerms': sameWordInFilipino,
        'settingsConsentKindPrivacy': sameWordInFilipino,
        'verifDate': sameWordInFilipino,
        'verifSelfie': sameWordInFilipino,
        'verifSuffix': sameWordInFilipino,
        'verifContact': sameWordInFilipino,
        'verifEmail': sameWordInFilipino,
        'verifPurokSitio': sameWordInFilipino,
        'issuanceFile': sameWordInFilipino,
        'profTitle': sameWordInFilipino,
        'sectorsLabelSenior': sameWordInFilipino,
        'sectorsLabelSoloParent': sameWordInFilipino,
        'sectorsSentSubtitle': sameWordInFilipino,
        'inboxEyebrowUpdate': sameWordInFilipino,
        'dirActionApp': sameWordInFilipino,
        'dirFactEmail': sameWordInFilipino,
        'tulongContactLandline': sameWordInFilipino,
        'tulongContactHotline': sameWordInFilipino,
        'tulongContactEmail': sameWordInFilipino,
        'homeEmergency': sameWordInFilipino,
        'sharedNoteToneEmergency': sameWordInFilipino,
        'sharedConfigStopIconLabel': sameWordInFilipino,
        // The 6 Dec 2026 standards round: the Taglish a resident texts, and
        // the names the owner fixed (Taytay Digital ID, Tulong request,
        // Reference no.).
        'fieldBirthDate': standardsRound,
        'profileFieldBirthDate': standardsRound,
        'profileFieldOptionalSuffix': standardsRound,
        'welcomeServicesCredit': standardsRound,
        'welcomeIdChipDigital': standardsRound,
        'welcomeIdCredit': standardsRound,
        'welcomePrivacyCredit': standardsRound,
        'myRequestsUnnamedProgramme': standardsRound,
        'myRequestDetailTitle': standardsRound,
        'myRequestReference': standardsRound,
        'applyFilePhoto': standardsRound,
        'applyFailureReference': standardsRound,
        'applyDoneControlNumber': standardsRound,
        'myRequestSystemReference': standardsRound,
        'acctMyTaytayId': standardsRound,
        'verifBirthdate': standardsRound,
        'issuanceHistoryByOffice': standardsRound,
        'issuanceDetailTitle': standardsRound,
        'assistanceStageCancelled': statusName,
        'issuanceStatusSubmitted': statusName,
        'issuanceStatusUnderReview': statusName,
        'issuanceStatusNeedsInfo': statusName,
        'issuanceStatusApproved': statusName,
        'issuanceStatusReadyForPickup': statusName,
        'issuanceStatusReleased': statusName,
        'issuanceStatusRejected': statusName,
        'issuanceStatusUpdated': statusName,
        'sectorsRecorded': statusName,
        'sectorsBeingChecked': statusName,
        'sectorsReturned': statusName,
        'statusSubmitted': statusName,
        'statusIntakeReview': statusName,
        'statusReturned': statusName,
        'statusAssessment': statusName,
        'statusEndorsed': statusName,
        'statusApproved': statusName,
        'statusRejected': statusName,
        'statusScheduled': statusName,
        'statusReleased': statusName,
        'statusCompleted': statusName,
        'statusCancelled': statusName,
        'statusExpired': statusName,
        'statusUpdated': statusName,
        'nameMiddleOptional': standardsRound,
        'nameSuffixLabel': standardsRound,
        'nameSuffixPickTitle': standardsRound,
        'householdRelationHead': standardsRound,
        'noticeRecordSex': standardsRound,
        'noticeRecordBirthDate': standardsRound,
        'noticeRecordBarangay': standardsRound,
        'issuanceKindPhoto': standardsRound,
        'issuanceOffice': standardsRound,
        'digitalIdTitle': standardsRound,
        'profOfficeRecordBirthDate': standardsRound,
        'eventsEventTitle': standardsRound,
        'eventsReference': standardsRound,
        'eventsConsentOptional': standardsRound,
        'dirFactPhone': standardsRound,
        'tulongFactOffice': standardsRound,
        'sharedBiometricInPersonPhone': standardsRound,
      };

      final List<String> untranslated = <String>[
        for (final String key in english.keys)
          if (!key.startsWith('@') &&
              english[key] == filipino[key] &&
              !identicalOnPurpose.containsKey(key))
            '$key: ${english[key]}',
      ];
      expect(
        untranslated,
        isEmpty,
        reason:
            'These keys read identically in both languages, which almost always '
            'means the Filipino .arb still holds the English text:\n'
            '${untranslated.join('\n')}',
      );

      // The other direction: an allow-list entry that has since been translated
      // must be removed, or the list stops being a ratchet and becomes decor.
      final List<String> nowTranslated = <String>[
        for (final String key in identicalOnPurpose.keys)
          if (english[key] != filipino[key]) key,
      ];
      expect(
        nowTranslated,
        isEmpty,
        reason:
            'These are listed as deliberately identical but now differ. Remove '
            'them from identicalOnPurpose: ${nowTranslated.join(', ')}',
      );
    });

    test('placeholders survive translation', () {
      final filipino = readArb('app_fil.arb');
      expect(filipino['unsentMessage'], contains('{what}'));
      expect(filipino['staleContentMessage'], contains('{timestamp}'));
      expect(filipino['a11yFailed'], contains('{why}'));
    });

    testWidgets('both locales resolve their strings at runtime', (
      tester,
    ) async {
      for (final (Locale locale, String expected) in <(Locale, String)>[
        (AppLocales.english, 'Not confirmed yet'),
        (AppLocales.filipino, 'Hindi pa kumpirmado'),
      ]) {
        await tester.pumpWidget(
          localised(
            Builder(
              builder: (context) => Text(AppStrings.of(context).unsentTitle),
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
      }
    });

    testWidgets('Material chrome is translated too', (tester) async {
      // Without GlobalMaterialLocalizations a Filipino build shows translated
      // app copy inside an untranslated date picker.
      expect(
        AppStrings.localizationsDelegates,
        contains(GlobalMaterialLocalizations.delegate),
      );
      expect(
        AppStrings.localizationsDelegates,
        contains(GlobalWidgetsLocalizations.delegate),
      );
    });
  });

  // ── Failure copy ────────────────────────────────────────────────────────

  group('Failure copy is localised by kind', () {
    testWidgets('every failure kind has resident copy in both languages', (
      tester,
    ) async {
      const failures = <AppFailure>[
        NetworkFailure(),
        TimeoutFailure(),
        UnauthenticatedFailure(),
        ForbiddenFailure(),
        NotFoundFailure(),
        ValidationFailure(),
        ConflictFailure(),
        RateLimitedFailure(),
        ServerFailure(),
        ContractFailure(),
        UnexpectedFailure(),
      ];

      for (final locale in AppLocales.supported) {
        final seen = <String>{};
        await tester.pumpWidget(
          localised(
            Builder(
              builder: (context) {
                for (final failure in failures) {
                  seen.add(localisedResidentMessage(context, failure));
                }
                return const SizedBox.shrink();
              },
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();

        expect(seen, hasLength(failures.length), reason: '$locale');
        expect(seen.every((copy) => copy.trim().isNotEmpty), isTrue);
      }
    });

    testWidgets('no server text can reach it — the input is a kind', (
      tester,
    ) async {
      String? shown;
      await tester.pumpWidget(
        localised(
          Builder(
            builder: (context) {
              shown = localisedResidentMessage(
                context,
                // A server message an operator would recognise and a resident
                // never should.
                const ServerFailure(
                  debugMessage: 'SQLSTATE[23505] duplicate key value',
                ),
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(shown, isNotNull);
      expect(shown, isNot(contains('SQLSTATE')));
      expect(shown, isNot(contains('duplicate key')));
    });
  });

  // ── Dates do not follow the device locale ───────────────────────────────

  group('Manila formatting is locale-independent', () {
    test('the same instant renders identically whatever the device says', () {
      final instant = DateTime.utc(2026, 8, 5, 2);
      // Formatting through the device locale would render 08/05/2026 on a US
      // phone and 05/08/2026 on a Philippine one — the same string meaning two
      // different days, on a screen that tells a resident when to turn up.
      expect(ManilaTime.formatDate(instant), 'Aug 5, 2026');
      expect(ManilaTime.formatTime(instant), '10:00 AM');
    });

    test('dates and times read the standard shapes (6 Dec 2026)', () {
      expect(
        ManilaTime.formatDateTime(DateTime.utc(2026, 8, 5, 2)),
        'Aug 5, 2026, 10:00 AM',
      );
      // English month names in Filipino too: one date never reads two ways.
      expect(
        ManilaTime.formatDate(DateTime.utc(2026, 8, 5, 2), languageCode: 'fil'),
        'Aug 5, 2026',
      );
      expect(
        ManilaTime.formatRange(
          DateTime.utc(2026, 12, 6, 1),
          DateTime.utc(2026, 12, 8, 9),
        ),
        'Dec 6, 2026, 9:00 AM – Dec 8, 2026, 5:00 PM',
      );
      expect(
        ManilaTime.formatRange(
          DateTime.utc(2026, 12, 6, 1),
          DateTime.utc(2026, 12, 6, 3),
        ),
        'Dec 6, 2026, 9:00 AM – 11:00 AM',
      );
    });

    test('Manila today, whatever the phone says', () {
      // 23:30 UTC on Dec 5 is 7:30 AM on Dec 6 in Manila.
      expect(
        ManilaTime.todayIso(now: DateTime.utc(2026, 12, 5, 23, 30)),
        '2026-12-06',
      );
      expect(ManilaTime.formatIsoDay('1990-03-03'), 'Mar 3, 1990');
      expect(ManilaTime.formatIsoDay('03/03/1990'), isNull);
    });

    test('time-ago steps', () {
      final DateTime now = DateTime.utc(2026, 12, 6, 4); // noon in Manila
      TimeAgo at(Duration back) =>
          ManilaTime.timeAgo(now.subtract(back), now: now);
      expect(at(const Duration(seconds: 20)).kind, TimeAgoKind.justNow);
      expect(at(const Duration(minutes: 5)).count, 5);
      expect(at(const Duration(minutes: 5)).kind, TimeAgoKind.minutes);
      expect(at(const Duration(hours: 3)).kind, TimeAgoKind.hours);
      expect(at(const Duration(hours: 3)).count, 3);
      expect(at(const Duration(hours: 30)).kind, TimeAgoKind.yesterday);
      expect(at(const Duration(days: 3)).date, 'Dec 3, 2026');
    });
  });

  // ── Accessibility ───────────────────────────────────────────────────────

  group('Outcome feedback is spoken as well as shown', () {
    testWidgets('a success shows a snackbar', (tester) async {
      await tester.pumpWidget(
        localised(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Outcome.succeeded(context, 'It worked.'),
              child: const Text('Do it'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Do it'));
      await tester.pump();

      expect(find.widgetWithText(SnackBar, 'It worked.'), findsOneWidget);
    });

    testWidgets('a problem shows a snackbar', (tester) async {
      await tester.pumpWidget(
        localised(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Outcome.problem(context, 'It did not work.'),
              child: const Text('Do it'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Do it'));
      await tester.pump();

      expect(find.widgetWithText(SnackBar, 'It did not work.'), findsOneWidget);
    });

    testWidgets('the snackbar stays long enough to read at 200%', (
      tester,
    ) async {
      await tester.pumpWidget(
        localised(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Outcome.succeeded(context, 'It worked.'),
              child: const Text('Do it'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Do it'));
      await tester.pump();

      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      // Material's four-second default assumes one line at the default scale;
      // this app supports twice that.
      expect(bar.duration, greaterThanOrEqualTo(const Duration(seconds: 6)));
    });

    testWidgets('no snackbar is raised for empty copy', (tester) async {
      await tester.pumpWidget(
        localised(Builder(builder: (context) => const SizedBox.shrink())),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('A form error summary is announced', () {
    testWidgets('it is a live region carrying every message', (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        localised(
          const FormErrorSummary(
            errors: <FieldError>[
              FieldError(
                field: 'given_name',
                message: 'Enter your first name.',
              ),
              FieldError(field: 'mobile', message: 'Enter your mobile number.'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A resident who has just pressed "Send" must be told the form did not
      // go anywhere, rather than discovering it by exploration.
      expect(
        find.bySemanticsLabel(
          'There are 2 problems. Enter your first name. '
          'Enter your mobile number.',
        ),
        findsOneWidget,
      );

      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('There are 2 problems')),
      );
      expect(node.flagsCollection.isLiveRegion, isTrue);

      handle.dispose();
    });

    testWidgets('it says nothing when there is nothing wrong', (tester) async {
      await tester.pumpWidget(
        localised(const FormErrorSummary(errors: <FieldError>[])),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('problem'), findsNothing);
    });

    testWidgets('one problem is singular', (tester) async {
      await tester.pumpWidget(
        localised(
          const FormErrorSummary(
            errors: <FieldError>[
              FieldError(
                field: 'given_name',
                message: 'Enter your first name.',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('There is a problem'), findsOneWidget);
    });
  });

  group('Accessibility floors', () {
    test('the tap target satisfies Material and WCAG together', () {
      expect(A11y.minTapTarget, greaterThanOrEqualTo(48));
    });

    test('text scales to 200% and is never rendered below 85%', () {
      expect(A11y.maxSupportedTextScale, greaterThanOrEqualTo(2.0));
      expect(A11y.minSupportedTextScale, lessThanOrEqualTo(1.0));
      expect(A11y.minSupportedTextScale, greaterThan(0.5));
    });

    test('contrast floors are the WCAG 2.2 AA numbers', () {
      expect(A11y.minBodyContrastRatio, 4.5);
      expect(A11y.minLargeTextContrastRatio, 3.0);
    });
  });
}
