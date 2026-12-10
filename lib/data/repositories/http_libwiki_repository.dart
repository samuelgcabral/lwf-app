import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/history.dart';
import '../models/note.dart';
import '../models/related.dart';
import '../models/search_result.dart';
import 'libwiki_repository.dart';

/// Real implementation, following the Java team's OpenAPI contract.
/// Enabled with `--dart-define=USE_MOCK=false`.
class HttpLibwikiRepository implements LibwikiRepository {
  HttpLibwikiRepository({
    required String apiUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  })  : _apiUrl = apiUrl.endsWith('/')
            ? apiUrl.substring(0, apiUrl.length - 1)
            : apiUrl,
        _client = client ?? http.Client();

  final String _apiUrl;
  final http.Client _client;
  final Duration timeout;

  static const _jsonHeaders = {'Content-Type': 'application/json'};

  /// `queryParameters` escapes values such as file paths.
  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_apiUrl$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const LibwikiException(genericErrorMessage);
    } catch (_) {
      // Network failure, CORS, DNS, connection refused...
      throw const LibwikiException(genericErrorMessage);
    }
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Object? body;
    try {
      body = response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }

    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw LibwikiException(
        _errorText(body) ?? genericErrorMessage,
        statusCode: status,
      );
    }
    if (body is! Map) {
      throw LibwikiException(genericErrorMessage, statusCode: status);
    }
    return body.cast<String, dynamic>();
  }

  /// The OpenAPI defines no error body: accept `error` or `message`.
  static String? _errorText(Object? body) {
    if (body is! Map) return null;
    for (final key in const ['error', 'message']) {
      final value = body[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  @override
  Future<SearchResponse> search(String query) async {
    final json = await _send(
      () => _client.get(_uri('/search', {'q': query})),
    );
    return SearchResponse.fromJson(json);
  }

  @override
  Future<FileHistory> history(String path) async {
    final json = await _send(
      () => _client.get(_uri('/history', {'path': path})),
    );
    return FileHistory.fromJson(json);
  }

  @override
  Future<List<RelatedFile>> related(String path) async {
    final json = await _send(
      () => _client.get(_uri('/related', {'path': path})),
    );
    return RelatedFile.listFromResponse(json);
  }

  @override
  Future<Note> createNote(NoteInput input) async {
    final json = await _send(
      () => _client.post(
        _uri('/notes'),
        headers: _jsonHeaders,
        body: jsonEncode(input.toJson()),
      ),
    );
    return Note.fromJson(json);
  }

  @override
  Future<Note> updateNote(int id, NoteInput input) async {
    final json = await _send(
      () => _client.put(
        _uri('/notes/$id'),
        headers: _jsonHeaders,
        body: jsonEncode(input.toJson()),
      ),
    );
    return Note.fromJson(json);
  }
}
