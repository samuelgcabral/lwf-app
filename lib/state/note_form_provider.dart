import 'package:flutter/foundation.dart';

import '../data/models/note.dart';
import '../data/models/search_result.dart';
import '../data/repositories/libwiki_repository.dart';

enum NoteField { title, body, files, author }

/// State and validation of the new note form.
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

  /// Messages from a 400 response, shown next to their fields.
  final Map<NoteField, String> _serverErrors = {};
  bool _disposed = false;

  /// API field names (`campos[].campo`) mapped to form fields.
  static const _apiFields = {
    'title': NoteField.title,
    'body': NoteField.body,
    'files': NoteField.files,
    'author': NoteField.author,
  };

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

  /// Normalizes (`#Regra de Negócio` → `regra-de-negócio`) and adds the tag.
  /// Returns `false` if the tag is empty, repeated or over the limit.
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
    // Editing a field clears the server's message for it.
    _serverErrors.remove(field);
    if (_serverErrors.isEmpty) _submitError = null;
    _notify();
  }

  // --------------------------------------------------------- validation

  /// Local validation first, then the server's message for the field.
  String? errorFor(NoteField field) =>
      _localErrorFor(field) ?? _serverErrors[field];

  String? _localErrorFor(NoteField field) => switch (field) {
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

  /// Errors only show after the user has touched the field.
  String? visibleErrorFor(NoteField field) =>
      _touched.contains(field) ? errorFor(field) : null;

  bool get isValid => NoteField.values.every((f) => errorFor(f) == null);

  /// Names of the missing required fields, for the notice next to the button.
  /// Server errors are not "missing": they show next to their fields.
  List<String> get missingFields => [
        for (final f in NoteField.values)
          if (_localErrorFor(f) != null)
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

  /// How the note will look in the search results.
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

  // ------------------------------------------------------------- submit

  /// Sends the note. Returns the saved note on success, `null` on error.
  Future<Note?> submit() async {
    _touched.addAll(NoteField.values);
    if (!isValid || _submitting) {
      _notify();
      return null;
    }
    _submitting = true;
    _submitError = null;
    _notify();
    Note? created;
    try {
      created = await _repo.createNote(toInput());
    } on LibwikiException catch (e) {
      _serverErrors.clear();
      final unmatched = <String>[];
      for (final MapEntry(key: campo, value: message)
          in e.fieldErrors.entries) {
        final field = _apiFields[campo];
        if (field == null) {
          unmatched.add(message);
        } else {
          _serverErrors[field] = message;
        }
      }
      // Messages for fields the form doesn't have go in the banner.
      _submitError = [e.message, ...unmatched].join(' ');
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
