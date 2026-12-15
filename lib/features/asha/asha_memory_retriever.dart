import '../../shared/models/maternal_models.dart';

/// Lightweight, deterministic memory retriever for Asha's Notebook.
///
/// Ranks [AshaMemoryItem] records without a vector database by combining:
/// 1. Category priority (core maternal stage, preferences, care, visits)
/// 2. Keyword overlap with the mother's current message
/// 3. Recency tie-breaker
abstract final class AshaMemoryRetriever {
  static const _stopWords = <String>{
    'the',
    'and',
    'for',
    'that',
    'this',
    'with',
    'have',
    'from',
    'your',
    'about',
    'what',
    'when',
    'how',
    'are',
    'you',
    'today',
    'please',
    'asha',
    'can',
    'will',
  };

  static int _categoryPriority(String category) => switch (category) {
    'stage' => 4,
    'preference' => 4,
    'care' => 3,
    'visit' => 3,
    _ => 1,
  };

  static Set<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3 && !_stopWords.contains(w))
        .toSet();
  }

  /// Selects up to [maxItems] most relevant memories for [query].
  static List<AshaMemoryItem> selectRelevant({
    required List<AshaMemoryItem> memories,
    required String query,
    int maxItems = 8,
  }) {
    if (memories.isEmpty) return const [];
    final queryTokens = _tokenize(query);

    final scored = <(AshaMemoryItem item, int score)>[];
    for (final item in memories) {
      final contentTokens = _tokenize(item.content);
      var overlap = 0;
      for (final token in queryTokens) {
        if (contentTokens.contains(token) ||
            item.category.toLowerCase().contains(token)) {
          overlap++;
        }
      }
      final score = _categoryPriority(item.category) + overlap * 5;
      scored.add((item, score));
    }

    scored.sort((a, b) {
      final cmp = b.$2.compareTo(a.$2);
      if (cmp != 0) return cmp;
      return b.$1.updatedAt.compareTo(a.$1.updatedAt);
    });

    return scored.take(maxItems).map((e) => e.$1).toList(growable: false);
  }
}
