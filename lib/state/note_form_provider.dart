import 'package:flutter/foundation.dart';

import '../data/models/note_input.dart';
import '../data/models/search_result.dart';
import '../data/repositories/libwiki_repository.dart';

enum NoteField { title, body, files, author }

/// Estado e validação do formulário de nova anotação.
class NoteFormProvider extends ChangeNotifier {
  NoteFormProvider(this._repo, {String? initialPath, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    if (initialPath != null && initialPath.isNotEmpty) {
      _files.add(initialPath);
    }
  }

  static const maxTitle = 120;
  static const maxBody = 1000;
  static const maxTags = 10;

  final LibwikiRepository _repo;
  final DateTime Function() _clock;

  String _title = '';
  String _body = '';
  String _author = '';
  final List<String> _files = [];
  final List<String> _tags = [];
  DateTime? _reviewDate;
  final Set<NoteField> _touched = {};
  bool _submitting = false;
  String? _submitError;
  bool _disposed = false;

  String get title => _title;
  String get body => _body;
  String get author => _author;
  List<String> get files => List.unmodifiable(_files);
  List<String> get tags => List.unmodifiable(_tags);
  DateTime? get reviewDate => _reviewDate;
  bool get submitting => _submitting;
  String? get submitError => _submitError;

  void setTitle(String v) => _update(() => _title = v, NoteField.title);
  void setBody(String v) => _update(() => _body = v, NoteField.body);
  void setAuthor(String v) => _update(() => _author = v, NoteField.author);

  void touch(NoteField field) {
    if (_touched.add(field)) _notify();
  }

  void addFile(String path) {
    if (path.isEmpty || _files.contains(path)) return;
    _update(() => _files.add(path), NoteField.files);
  }

  void removeFile(String path) =>
      _update(() => _files.remove(path), NoteField.files);

  /// Normaliza (`#Regra de Negócio` → `regra-de-negócio`) e adiciona.
  /// Devolve `false` se a tag for vazia, repetida ou passar do limite.
  bool addTag(String raw) {
    final tag = raw
        .trim()
        .replaceFirst(RegExp(r'^#+'), '')
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '-');
    if (tag.isEmpty || _tags.contains(tag) || _tags.length >= maxTags) {
      return false;
    }
    _tags.add(tag);
    _notify();
    return true;
  }

  void removeTag(String tag) {
    _tags.remove(tag);
    _notify();
  }

  void setReviewDate(DateTime? date) {
    _reviewDate = date;
    _notify();
  }

  void _update(VoidCallback change, NoteField field) {
    change();
    _touched.add(field);
    _submitError = null;
    _notify();
  }

  // --------------------------------------------------------- validação

  String? errorFor(NoteField field) => switch (field) {
        NoteField.title => _title.trim().isEmpty
            ? 'Informe um título.'
            : _title.trim().length > maxTitle
                ? 'Use no máximo $maxTitle caracteres.'
                : null,
        NoteField.body => _body.trim().isEmpty
            ? 'Explique a regra ou decisão.'
            : _body.length > maxBody
                ? 'A explicação passou de $maxBody caracteres.'
                : null,
        NoteField.files =>
          _files.isEmpty ? 'Ligue a anotação a pelo menos um arquivo.' : null,
        NoteField.author =>
          _author.trim().isEmpty ? 'Informe quem está registrando.' : null,
      };

  /// Erro só aparece depois que o usuário mexeu no campo.
  String? visibleErrorFor(NoteField field) =>
      _touched.contains(field) ? errorFor(field) : null;

  bool get isValid => NoteField.values.every((f) => errorFor(f) == null);

  /// Nomes dos campos obrigatórios que faltam, para o aviso ao lado do botão.
  List<String> get missingFields => [
        for (final f in NoteField.values)
          if (errorFor(f) != null)
            switch (f) {
              NoteField.title => 'título',
              NoteField.body => 'explicação',
              NoteField.files => 'arquivo ligado',
              NoteField.author => 'autor',
            },
      ];

  NoteInput toInput() => NoteInput(
        title: _title.trim(),
        body: _body.trim(),
        files: List.of(_files),
        tags: List.of(_tags),
        author: _author.trim(),
        reviewDate: _reviewDate,
      );

  /// Como a nota vai aparecer nos resultados de busca.
  SearchResult get preview {
    final body = _body.trim();
    final short = body.length > 90
        ? '${body.substring(0, body.lastIndexOf(' ', 90).clamp(1, 90))}…'
        : body;
    return SearchResult(
      type: ResultType.note,
      title: _title.trim().isEmpty ? 'Título da anotação' : _title.trim(),
      snippet: short.isEmpty ? 'A explicação aparece aqui.' : short,
      path: _files.isEmpty ? '' : _files.first,
      author: _author.trim().isEmpty ? 'Autor' : _author.trim(),
      date: _clock(),
      tags: List.of(_tags),
      reviewDate: _reviewDate,
    );
  }

  // ------------------------------------------------------------- envio

  /// Envia a nota. Devolve a resposta em caso de sucesso, `null` em erro.
  Future<NoteCreated?> submit() async {
    _touched.addAll(NoteField.values);
    if (!isValid || _submitting) {
      _notify();
      return null;
    }
    _submitting = true;
    _submitError = null;
    _notify();
    NoteCreated? created;
    try {
      created = await _repo.createNote(toInput());
    } on LibwikiException catch (e) {
      _submitError = e.message;
    } catch (_) {
      _submitError = 'Não foi possível salvar a anotação. Tente de novo.';
    }
    _submitting = false;
    _notify();
    return created;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
