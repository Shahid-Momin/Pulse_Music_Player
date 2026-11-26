import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/constants/app_constants.dart';
import '../models/song.dart';

enum ItunesErrorKind { offline, timeout, rateLimited, server, invalidResponse }

class ItunesException implements Exception {
  const ItunesException(this.kind, this.message);
  final ItunesErrorKind kind;
  final String message;

  @override
  String toString() => 'ItunesException($kind): $message';
}

abstract class SongSearcher {
  Future<List<Song>> search(
    String term, {
    int limit = AppConstants.searchLimit,
    bool forceRefresh = false,
  });
}

class _CacheEntry {
  _CacheEntry(this.songs, this.at);
  final List<Song> songs;
  final DateTime at;
}

class ITunesService implements SongSearcher {
  ITunesService({Dio? dio, DateTime Function()? now})
      : _dio = dio ?? _defaultDio(),
        _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  final Map<String, _CacheEntry> _cache = {};
  final List<DateTime> _calls = [];
  DateTime? _blockedUntil;

  static Dio _defaultDio() => Dio(
        BaseOptions(
          baseUrl: 'https://itunes.apple.com',
          connectTimeout: AppConstants.requestTimeout,
          receiveTimeout: AppConstants.requestTimeout,
          sendTimeout: AppConstants.requestTimeout,
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );

  @override
  Future<List<Song>> search(
    String term, {
    int limit = AppConstants.searchLimit,
    bool forceRefresh = false,
  }) async {
    final cleaned = term.trim();
    if (cleaned.isEmpty) return const [];

    final key = '${cleaned.toLowerCase()}|$limit';
    final now = _now();

    if (!forceRefresh) {
      final hit = _cache[key];
      if (hit != null && now.difference(hit.at) < AppConstants.cacheTtl) {
        return hit.songs;
      }
    }

    final blocked = _blockedUntil;
    if (blocked != null && now.isBefore(blocked)) {
      throw const ItunesException(
        ItunesErrorKind.rateLimited,
        'Too many requests. Please wait a minute and try again.',
      );
    }

    _calls.removeWhere((t) => now.difference(t) >= const Duration(minutes: 1));
    if (_calls.length >= AppConstants.maxCallsPerMinute) {
      throw const ItunesException(
        ItunesErrorKind.rateLimited,
        'You are searching very fast. Give it a few seconds and retry.',
      );
    }
    _calls.add(now);

    final Response<dynamic> res;
    try {
      res = await _dio.get<dynamic>(
        '/search',
        queryParameters: {
          'term': cleaned,
          'media': 'music',
          'entity': 'song',
          'limit': limit,
        },
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }

    final status = res.statusCode ?? 0;
    if (status == 403 || status == 429) {
      _blockedUntil = now.add(AppConstants.rateLimitBackoff);
      throw const ItunesException(
        ItunesErrorKind.rateLimited,
        'Too many requests. Please wait a minute and try again.',
      );
    }
    if (status < 200 || status >= 300) {
      throw ItunesException(
        ItunesErrorKind.server,
        'The music service had a problem (code $status). Please retry.',
      );
    }

    final songs = parseSongs(res.data);
    _cache[key] = _CacheEntry(songs, now);
    return songs;
  }

  static List<Song> parseSongs(Object? body) {
    final Object? decoded;
    try {
      decoded = body is String ? jsonDecode(body) : body;
    } on FormatException {
      throw const ItunesException(
        ItunesErrorKind.invalidResponse,
        'Received an unexpected response. Please retry.',
      );
    }
    if (decoded is! Map) {
      throw const ItunesException(
        ItunesErrorKind.invalidResponse,
        'Received an unexpected response. Please retry.',
      );
    }
    final results = decoded['results'];
    if (results is! List) return const [];

    final seen = <int>{};
    final songs = <Song>[];
    for (final item in results) {
      final song = Song.tryFromJson(item);
      if (song != null && seen.add(song.id)) songs.add(song);
    }
    return songs;
  }

  ItunesException _mapDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ItunesException(
          ItunesErrorKind.timeout,
          'The request timed out. Check your connection and retry.',
        );
      case DioExceptionType.connectionError:
        return const ItunesException(
          ItunesErrorKind.offline,
          'No internet connection. Check your network and retry.',
        );
      default:
        return const ItunesException(
          ItunesErrorKind.offline,
          'Could not reach the music service. Check your connection.',
        );
    }
  }
}
