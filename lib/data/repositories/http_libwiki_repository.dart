import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/history.dart';
import '../models/note_input.dart';
import '../models/related.dart';
import '../models/search_result.dart';
import 'libwiki_repository.dart';

/// Implementação real, seguindo o contrato da API.
/// Ativada com `useMock = false` em core/config.dart.
class HttpLibwikiRepository implements LibwikiRepository {
  HttpLibwikiRepository({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  })  : _baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl,
        _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;
  final Duration timeout;

  /// TODO(api): preencher quando existir um endpoint de status do índice.
  @override
  DateTime? get indexedAt => null;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const LibwikiException('A API demorou demais para responder.');
    } on http.ClientException {
      throw const LibwikiException('Não foi possível conectar à API.');
    }
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Object? body;
    try {
      body = response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok) {
      final message = body is Map && body['error'] is String
          ? body['error'] as String
          : 'Erro inesperado da API (${response.statusCode}).';
      throw LibwikiException(message, statusCode: response.statusCode);
    }
    if (body is! Map<String, dynamic>) {
      throw const LibwikiException('Resposta da API em formato inesperado.');
    }
    return body;
  }

  @override
  Future<List<SearchResult>> search(String query) async {
    final json = await _send(
      () => _client.get(_uri('/search', {'q': query})),
    );
    return ((json['results'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SearchResult.fromJson)
        .toList();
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
    return ((json['related'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RelatedFile.fromJson)
        .toList();
  }

  @override
  Future<NoteCreated> createNote(NoteInput input) async {
    final json = await _send(
      () => _client.post(
        _uri('/notes'),
        headers: const {'Content-Type': 'application/json; charset=utf-8'},
        body: jsonEncode(input.toJson()),
      ),
    );
    return NoteCreated.fromJson(json);
  }

  /// Sem endpoint próprio: reaproveita /search e fica com os arquivos.
  /// TODO(api): confirmar se haverá um endpoint de listagem de arquivos.
  @override
  Future<List<String>> suggestFiles(String query) async {
    if (query.trim().length < 2) return const [];
    final results = await search(query);
    return results
        .where((r) => r.type == ResultType.file)
        .map((r) => r.path)
        .toSet()
        .take(8)
        .toList();
  }
}
