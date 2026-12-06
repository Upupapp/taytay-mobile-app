import '../../api/api_client.dart';
import '../../api/api_transport.dart';
import '../../result/result.dart';
import '../vocabulary.dart';

/// `GET /vocabularies` (public, standards round 6 Dec 2026), read once per
/// launch and kept in memory. A list or limit the answer lacks keeps its
/// bundled value, so a missing field never empties a picker.
class ApiVocabulary implements VocabularySource {
  ApiVocabulary({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;
  Vocabulary _current = Vocabulary.bundled;
  Future<Vocabulary>? _loading;

  static const String path = 'vocabularies';

  @override
  Vocabulary get current => _current;

  @override
  Future<Vocabulary> load() => _loading ??= _read();

  Future<Vocabulary> _read() async {
    final response = await _apiClient.send<Vocabulary>(
      method: HttpMethod.get,
      path: path,
      authenticated: false,
      decode: decode,
    );
    if (response case Ok(:final value)) {
      _current = value.data;
    } else {
      // Read again next time: a failure is not remembered as the answer.
      _loading = null;
    }
    return _current;
  }

  /// The answer as a [Vocabulary]; what is missing or malformed stays bundled.
  static Vocabulary decode(Object? data) {
    const Vocabulary fallback = Vocabulary.bundled;
    if (data is! Map<String, dynamic>) return fallback;
    final List<VocabularyEntry> relations = _entries(data['relation']);
    final List<VocabularyEntry> idTypes = _entries(data['id_type']);
    final Object? rawSuffixes = data['name_suffix'];
    final List<String> suffixes = rawSuffixes is List<dynamic>
        ? rawSuffixes
              .whereType<String>()
              .map((String s) => s.trim())
              .where((String s) => s.isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    final Object? amounts = data['amount_max_centavos'];
    final Object? assistance = amounts is Map<String, dynamic>
        ? amounts['assistance']
        : null;
    return Vocabulary(
      relations: relations.isEmpty ? fallback.relations : relations,
      idTypes: idTypes.isEmpty ? fallback.idTypes : idTypes,
      suffixes: suffixes.isEmpty ? fallback.suffixes : suffixes,
      assistanceMaxCentavos: assistance is int && assistance > 0
          ? assistance
          : fallback.assistanceMaxCentavos,
    );
  }

  static List<VocabularyEntry> _entries(Object? raw) {
    if (raw is! List<dynamic>) return const <VocabularyEntry>[];
    return <VocabularyEntry>[
      for (final Object? item in raw)
        if (item is Map<String, dynamic> &&
            item['key'] is String &&
            (item['key'] as String).trim().isNotEmpty)
          VocabularyEntry(
            (item['key'] as String).trim(),
            item['label'] is String
                ? (item['label'] as String).trim()
                : (item['key'] as String).trim(),
          ),
    ];
  }
}
