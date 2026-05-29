import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../storage/local_db.dart';

class CachedResult<T> {
  const CachedResult({
    required this.data,
    required this.isStale,
    required this.fetchedAtMs,
  });

  final T data;
  final bool isStale;
  final int fetchedAtMs;
}

Future<CachedResult<T>> cachedRemote<T>({
  required LocalDb localDb,
  required String cacheKey,
  required Duration freshness,
  required Future<T> Function() fetch,
  required T Function(dynamic json) decode,
  required dynamic Function(T value) encode,
}) async {
  // sqflite não está disponível no Flutter web; chamadas diretas à API.
  if (kIsWeb) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final fresh = await fetch();
    return CachedResult(data: fresh, isStale: false, fetchedAtMs: now);
  }

  final db = await localDb.db;
  final now = DateTime.now().millisecondsSinceEpoch;
  final freshnessMs = freshness.inMilliseconds;

  final rows = await db.query(
    'cache_entries',
    where: 'key = ?',
    whereArgs: [cacheKey],
    limit: 1,
  );
  final row = rows.isNotEmpty ? rows.first : null;
  final cachedPayload = row?['payload'] as String?;
  final cachedFetchedAt = (row?['fetched_at'] as int?) ?? 0;
  final hasCached = cachedPayload != null && cachedPayload.isNotEmpty;

  if (hasCached && now - cachedFetchedAt <= freshnessMs) {
    final cached = decode(jsonDecode(cachedPayload));
    return CachedResult(
      data: cached,
      isStale: false,
      fetchedAtMs: cachedFetchedAt,
    );
  }

  try {
    final fresh = await fetch();
    final payload = jsonEncode(encode(fresh));
    await db.insert(
      'cache_entries',
      {
        'key': cacheKey,
        'payload': payload,
        'fetched_at': now,
        'ttl_ms': freshnessMs,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return CachedResult(data: fresh, isStale: false, fetchedAtMs: now);
  } catch (error) {
    if (hasCached && _isNetworkish(error)) {
      final cached = decode(jsonDecode(cachedPayload));
      return CachedResult(
        data: cached,
        isStale: true,
        fetchedAtMs: cachedFetchedAt,
      );
    }
    rethrow;
  }
}

bool _isNetworkish(Object error) {
  if (error is! DioException) return false;
  return error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout;
}

