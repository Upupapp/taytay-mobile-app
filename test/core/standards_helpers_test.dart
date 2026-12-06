import 'package:flutter_test/flutter_test.dart';
import 'package:taytay_resident/core/forms/address.dart';
import 'package:taytay_resident/core/forms/person_name.dart';
import 'package:taytay_resident/core/forms/phone.dart';
import 'package:taytay_resident/core/vocabulary/data/vocabulary_api.dart';
import 'package:taytay_resident/core/vocabulary/vocabulary.dart';
import 'package:taytay_resident/features/household/domain/household_summary.dart';

// The 6 Dec 2026 standards round: one helper per kind of value (names,
// mobiles, addresses) and the server's vocabulary. Synthetic values only.

void main() {
  group('names in four parts (TD-01, TD-02, TD-05)', () {
    test('the display form: first, middle initial, last, suffix', () {
      const PersonNameParts parts = PersonNameParts(
        first: 'Juan',
        middle: 'Santos',
        last: 'Dela Cruz',
        suffix: 'Jr.',
      );
      expect(parts.display, 'Juan S. Dela Cruz Jr.');
      expect(parts.isComplete, isTrue);
    });

    test('a two-word last name is never split', () {
      const PersonNameParts parts = PersonNameParts(
        first: 'Maria',
        last: 'De Los Santos',
      );
      expect(parts.display, 'Maria De Los Santos');
    });

    test('first and last are needed; spaces are collapsed', () {
      expect(const PersonNameParts(first: 'Ana').isComplete, isFalse);
      expect(
        const PersonNameParts(first: '  Ana  Marie ', last: 'Reyes').trimmed(),
        const PersonNameParts(first: 'Ana Marie', last: 'Reyes'),
      );
    });

    test('the greeting is the first name, never a split of the last', () {
      expect(
        greetingName(firstName: 'Ana Marie', displayName: 'X'),
        'Ana Marie',
      );
      expect(greetingName(displayName: 'Pedro Reyes'), 'Pedro');
      expect(greetingName(), isNull);
    });

    test('the redacted toString never prints a name', () {
      expect(
        const PersonNameParts(first: 'Juan', last: 'Cruz').toString(),
        isNot(contains('Juan')),
      );
    });
  });

  group('mobiles (TD-07, TV-23)', () {
    test('any form a resident types reads as one mobile', () {
      for (final String typed in <String>[
        '09171234567',
        '+63 917 123 4567',
        '639171234567',
        '9171234567',
        '0917-123-4567',
        '(0917) 123 4567',
      ]) {
        expect(PhilippineMobile.normalise(typed), '09171234567', reason: typed);
      }
    });

    test('what is not a mobile is refused', () {
      for (final String typed in <String>[
        '02 8123 4567',
        '0917123456',
        'abc',
      ]) {
        expect(PhilippineMobile.reads(typed), isFalse, reason: typed);
      }
    });

    test('shown as 0917 123 4567; empty is a dash; a landline as typed', () {
      expect(PhilippineMobile.display('+639171234567'), '0917 123 4567');
      expect(PhilippineMobile.display(''), '—');
      expect(PhilippineMobile.display('(02) 8123 4567'), '(02) 8123 4567');
      expect(PhilippineMobile.same('09171234567', '+63 917 123 4567'), isTrue);
    });
  });

  group('addresses (TD-12, TV-26)', () {
    test('built from parts, small to large', () {
      expect(
        addressLine(
          street: '12 Rizal Ave',
          purok: '3',
          barangayName: 'Dolores',
        ),
        '12 Rizal Ave, Purok 3, Brgy. Dolores',
      );
      expect(
        addressLine(
          street: '12 Rizal Ave',
          barangayName: 'Dolores',
          withTown: true,
        ),
        '12 Rizal Ave, Brgy. Dolores, Taytay, Rizal',
      );
    });

    test('never "Purok Purok"', () {
      expect(purokShown('Purok 3'), 'Purok 3');
      expect(purokShown('prk. 4'), 'prk. 4');
      expect(purokShown('Sitio Uno'), 'Sitio Uno');
      expect(purokShown('5'), 'Purok 5');
      expect(addressLine(purok: 'Purok 3'), 'Purok 3');
    });
  });

  group('the server vocabulary', () {
    test('reads relations, ID types, suffixes and the Tulong maximum', () {
      final Vocabulary vocabulary = ApiVocabulary.decode(<String, dynamic>{
        'relation': <dynamic>[
          <String, dynamic>{'key': 'spouse', 'label': 'Spouse'},
          <String, dynamic>{'key': 'non-relative', 'label': 'Non-relative'},
        ],
        'id_type': <dynamic>[
          <String, dynamic>{'key': 'philid', 'label': 'PhilSys National ID'},
        ],
        'name_suffix': <dynamic>['Jr.', 'Sr.'],
        'amount_max_centavos': <String, dynamic>{'assistance': 2000000000},
      });
      expect(vocabulary.relations.map((VocabularyEntry e) => e.key), <String>[
        'spouse',
        'non-relative',
      ]);
      expect(vocabulary.idTypes.single.key, 'philid');
      expect(vocabulary.suffixes, <String>['Jr.', 'Sr.']);
      expect(vocabulary.assistanceMaxCentavos, 2000000000);
    });

    test('a missing or malformed answer keeps the bundled lists', () {
      final Vocabulary vocabulary = ApiVocabulary.decode(<String, dynamic>{
        'relation': 'spouse',
        'amount_max_centavos': <String, dynamic>{'assistance': -1},
      });
      expect(vocabulary.relations, Vocabulary.bundled.relations);
      expect(vocabulary.suffixes, nameSuffixes);
      expect(
        vocabulary.assistanceMaxCentavos,
        Vocabulary.bundled.assistanceMaxCentavos,
      );
      expect(ApiVocabulary.decode(null).idTypes, Vocabulary.bundled.idTypes);
    });
  });

  group('household relation: the one list (TD-16)', () {
    test('reads each key; a stored "other" is Not said, never the head', () {
      expect(
        HouseholdRelationship.fromRaw('non-relative'),
        HouseholdRelationship.nonRelative,
      );
      expect(
        HouseholdRelationship.fromRaw(' sibling '),
        HouseholdRelationship.sibling,
      );
      expect(
        HouseholdRelationship.fromRaw('other'),
        HouseholdRelationship.notSaid,
      );
      expect(
        HouseholdRelationship.fromRaw(null),
        HouseholdRelationship.notSaid,
      );
      expect(HouseholdRelationship.fromRaw(''), HouseholdRelationship.notSaid);
    });
  });
}
