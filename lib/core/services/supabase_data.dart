import 'dart:math';

import 'supabase_client.dart';

String createUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex =
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class DataDocument {
  const DataDocument(this._values);

  final Map<String, dynamic> _values;

  String get id =>
      '${_values['productId'] ?? _values['slug'] ?? _values['id'] ?? ''}';
  Map<String, dynamic> data() => _values;
}

class DataSnapshot {
  const DataSnapshot(this.docs);

  final List<DataDocument> docs;
  bool get isEmpty => docs.isEmpty;
  int get size => docs.length;
  DataDocument? doc(String id) {
    for (final document in docs) {
      if (document.id == id) return document;
    }
    return null;
  }
}

Stream<DataSnapshot> watchTable(
  String table, {
  String? orderBy,
  bool descending = false,
  int? limit,
}) {
  return SupabaseConfig.client
      .from(table)
      .stream(primaryKey: ['id']).map((rows) {
    final sorted = rows.map((row) => DataDocument(dbToApp(row))).toList();
    if (orderBy != null) {
      sorted.sort((left, right) {
        final a = left.data()[orderBy];
        final b = right.data()[orderBy];
        final comparison = _compare(a, b);
        return descending ? -comparison : comparison;
      });
    }
    return DataSnapshot(limit == null ? sorted : sorted.take(limit).toList());
  });
}

Stream<DataDocument?> watchRow(String table, String id) =>
    watchTable(table).map((snapshot) => snapshot.doc(id));

Stream<Set<String>> watchFavoriteProductIds(String userId) =>
    SupabaseConfig.client
        .from('favorites')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((rows) => rows
            .map((row) => row['product_id']?.toString())
            .whereType<String>()
            .toSet());

Future<DataSnapshot> fetchTable(
  String table, {
  String? orderBy,
  bool descending = false,
  int? limit,
}) async {
  final rows = await SupabaseConfig.client.from(table).select();
  final sorted = (rows as List)
      .map(
          (row) => DataDocument(dbToApp(Map<String, dynamic>.from(row as Map))))
      .toList();
  if (orderBy != null) {
    sorted.sort((left, right) {
      final comparison = _compare(left.data()[orderBy], right.data()[orderBy]);
      return descending ? -comparison : comparison;
    });
  }
  return DataSnapshot(limit == null ? sorted : sorted.take(limit).toList());
}

Map<String, dynamic> dbToApp(Map<String, dynamic> row) => {
      for (final entry in row.entries) _toCamel(entry.key): entry.value,
    };

Map<String, dynamic> appToDb(Map<String, dynamic> row) => {
      for (final entry in row.entries) _toSnake(entry.key): entry.value,
    };

String _toCamel(String value) => value.replaceAllMapped(
      RegExp(r'_([a-z])'),
      (match) => match.group(1)!.toUpperCase(),
    );

String _toSnake(String value) => value.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );

int _compare(Object? a, Object? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  if (a is num && b is num) return a.compareTo(b);
  return a.toString().compareTo(b.toString());
}
