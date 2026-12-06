import '../forms/person_name.dart';

/// One stored key and the English words the server shows it as.
class VocabularyEntry {
  const VocabularyEntry(this.key, this.label);

  final String key;
  final String label;
}

/// The server's one vocabulary (`GET /vocabularies`, standards round,
/// 6 Dec 2026): the keys a client sends and the limits it checks against.
///
/// The app sends a **key**, never a label (an ID type is `drivers_license`,
/// not "Driver's license"), and reads the lists and limits here instead of
/// keeping its own. [bundled] is what the server publishes today: it stands
/// in until the read answers, in a dev mock build, and when the read fails, so
/// a form never waits on it.
class Vocabulary {
  const Vocabulary({
    required this.relations,
    required this.idTypes,
    required this.suffixes,
    required this.assistanceMaxCentavos,
  });

  /// How a member stands to the household's head (owner decision TD-16):
  /// head, spouse, child, parent, sibling, relative, non-relative.
  final List<VocabularyEntry> relations;

  /// ID types a verification may be sent with.
  final List<VocabularyEntry> idTypes;

  /// The suffix select, without "None".
  final List<String> suffixes;

  /// The most a Tulong request may ask for (`amount_max_centavos.assistance`).
  final int assistanceMaxCentavos;

  /// The relations a member other than the head may hold.
  List<VocabularyEntry> get memberRelations => relations
      .where((VocabularyEntry entry) => entry.key != 'head')
      .toList(growable: false);

  static const Vocabulary bundled = Vocabulary(
    relations: <VocabularyEntry>[
      VocabularyEntry('head', 'Head'),
      VocabularyEntry('spouse', 'Spouse'),
      VocabularyEntry('child', 'Child'),
      VocabularyEntry('parent', 'Parent'),
      VocabularyEntry('sibling', 'Sibling'),
      VocabularyEntry('relative', 'Relative'),
      VocabularyEntry('non-relative', 'Non-relative'),
    ],
    idTypes: <VocabularyEntry>[
      VocabularyEntry('philid', 'PhilSys ID (PhilID)'),
      VocabularyEntry('drivers_license', 'Driver’s license'),
      VocabularyEntry('passport', 'Passport'),
      VocabularyEntry('umid', 'UMID'),
      VocabularyEntry('postal', 'Postal ID'),
      VocabularyEntry('voters', 'Voter’s ID'),
      VocabularyEntry('sss', 'SSS ID'),
      VocabularyEntry('other', 'Other government ID'),
    ],
    suffixes: nameSuffixes,
    assistanceMaxCentavos: 2000000000,
  );
}

/// Where the app reads the vocabulary from.
abstract interface class VocabularySource {
  /// What was last read, or [Vocabulary.bundled] before any read.
  Vocabulary get current;

  /// Reads it once (later calls answer from memory); never fails: a failed
  /// read answers [Vocabulary.bundled].
  Future<Vocabulary> load();
}

/// The vocabulary the app was built with. Dev mock builds and tests.
class BundledVocabulary implements VocabularySource {
  const BundledVocabulary();

  @override
  Vocabulary get current => Vocabulary.bundled;

  @override
  Future<Vocabulary> load() async => Vocabulary.bundled;
}
