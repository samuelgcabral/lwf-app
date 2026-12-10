import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../data/repositories/libwiki_repository.dart';
import '../../state/note_form_provider.dart';
import '../../state/search_provider.dart';
import '../../state/session_paths.dart';
import '../widgets/panel.dart';
import '../widgets/result_card.dart';
import '../widgets/tag_chip.dart';

/// Screen 3: new note (`/anotacao/nova`, optional `?path=`).
class NoteFormScreen extends StatelessWidget {
  const NoteFormScreen({super.key, this.initialPath});

  final String? initialPath;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => NoteFormProvider(
        context.read<LibwikiRepository>(),
        initialPath: initialPath,
      ),
      child: Scaffold(body: _NoteFormView(initialPath: initialPath)),
    );
  }
}

class _NoteFormView extends StatelessWidget {
  const _NoteFormView({this.initialPath});

  final String? initialPath;

  @override
  Widget build(BuildContext context) {
    final compact = AppSizes.isCompact(context);
    return SingleChildScrollView(
      child: PageContainer(
        vertical: compact ? 24 : 36,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Nova anotação',
                  style: AppFonts.heading(compact ? 26 : 32)),
            ),
            const SizedBox(height: 8),
            Text(
              'Registre uma regra ou decisão que não está no Git. '
              'Ela aparece na busca como qualquer commit.',
              style: AppFonts.body(15, color: AppColors.textMuted),
            ),
            const SizedBox(height: 28),
            if (compact) ...[
              _Form(initialPath: initialPath),
              const SizedBox(height: 28),
              const _SideColumn(),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _Form(initialPath: initialPath)),
                  const SizedBox(width: 40),
                  const SizedBox(width: 440, child: _SideColumn()),
                ],
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- form

class _Form extends StatefulWidget {
  const _Form({this.initialPath});

  final String? initialPath;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _author = TextEditingController();
  final _tag = TextEditingController();
  final _tagFocus = FocusNode();
  final _reviewText = TextEditingController();

  @override
  void dispose() {
    for (final c in [_title, _body, _author, _tag, _reviewText]) {
      c.dispose();
    }
    _tagFocus.dispose();
    super.dispose();
  }

  Future<void> _pickDate(NoteFormProvider form) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: form.reviewDate ?? DateTime(now.year, now.month + 6, 1),
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      helpText: 'Revisar em',
      cancelText: 'Cancelar',
      confirmText: 'Definir',
    );
    if (picked != null) {
      form.setReviewDate(picked);
      _reviewText.text = formatDate(picked);
    }
  }

  void _addTag(NoteFormProvider form) {
    final text = _tag.text;
    if (text.trim().isEmpty) return;
    if (form.addTag(text)) {
      _tag.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(form.tags.length >= NoteFormProvider.maxTags
            ? 'Limite de ${NoteFormProvider.maxTags} tags.'
            : 'Essa tag já foi adicionada.'),
        duration: const Duration(seconds: 2),
      ));
    }
    _tagFocus.requestFocus();
  }

  Future<void> _save(NoteFormProvider form) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final search = context.read<SearchProvider>();
    final created = await form.submit();
    if (created == null) return;
    search.markStale();
    messenger.showSnackBar(const SnackBar(
      content: Text(
        'Anotação salva. Ela já aparece na busca e na linha do tempo.',
      ),
    ));
    router.go(Routes.fileWith(form.files.first));
  }

  void _cancel() {
    final path = widget.initialPath;
    if (path != null && path.isNotEmpty) {
      context.go(Routes.fileWith(path));
    } else {
      context.go(Routes.searchWith(lastSearchQuery.value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<NoteFormProvider>();
    final compact = AppSizes.isCompact(context);

    final author = _Field(
      label: 'Autor',
      required: true,
      child: TextField(
        controller: _author,
        onChanged: form.setAuthor,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        decoration: InputDecoration(
          hintText: 'Seu nome',
          errorText: form.visibleErrorFor(NoteField.author),
        ),
      ),
    );

    final review = _Field(
      label: 'Revisar em',
      helper: 'Avisamos quando chegar a hora de revisar, '
          'para a regra não ficar velha.',
      child: TextField(
        controller: _reviewText,
        readOnly: true,
        onTap: () => _pickDate(form),
        decoration: InputDecoration(
          hintText: 'DD/MM/AAAA (opcional)',
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (form.reviewDate != null)
                IconButton(
                  tooltip: 'Remover data de revisão',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    form.setReviewDate(null);
                    _reviewText.clear();
                  },
                ),
              IconButton(
                tooltip: 'Escolher data de revisão',
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                onPressed: () => _pickDate(form),
              ),
            ],
          ),
        ),
      ),
    );

    return Panel(
      radius: 16,
      padding: EdgeInsets.all(compact ? 20 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Field(
            label: 'Título',
            required: true,
            child: TextField(
              controller: _title,
              onChanged: form.setTitle,
              maxLength: NoteFormProvider.maxTitle,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'Ex.: Regra de cancelamento de agendamento',
                errorText: form.visibleErrorFor(NoteField.title),
                counterText: '',
              ),
            ),
          ),
          _Field(
            label: 'Explicação da regra',
            required: true,
            child: TextField(
              controller: _body,
              onChanged: form.setBody,
              minLines: 5,
              maxLines: 10,
              maxLength: NoteFormProvider.maxBody,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: 'O que a regra diz e, principalmente, por quê.',
                errorText: form.visibleErrorFor(NoteField.body),
                alignLabelWithHint: true,
              ),
              buildCounter: (context,
                      {required currentLength,
                      required isFocused,
                      required maxLength}) =>
                  Text('$currentLength / $maxLength',
                      style: AppFonts.body(12, color: AppColors.textMuted)),
            ),
          ),
          _Field(
            label: 'Arquivos ligados',
            required: true,
            helper: 'Sugerimos arquivos vistos nas buscas. Ou digite o caminho '
                'completo e tecle Enter.',
            child: _FilesInput(form: form),
          ),
          _Field(
            label: 'Tags',
            helper: 'Pressione Enter para adicionar.',
            child: _ChipBox(
              children: [
                for (final t in form.tags)
                  TagChip(t, onRemove: () => form.removeTag(t)),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _tag,
                    focusNode: _tagFocus,
                    onSubmitted: (_) => _addTag(form),
                    style: AppFonts.body(14),
                    decoration: InputDecoration(
                      hintText: 'adicionar tag',
                      hintStyle:
                          AppFonts.body(13, color: AppColors.placeholder),
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (compact) ...[
            author,
            review,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: author),
                const SizedBox(width: 24),
                Expanded(child: review),
              ],
            ),
          const Divider(height: 32, color: AppColors.border),
          if (form.submitError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(form.submitError!,
                            style: AppFonts.body(14, color: AppColors.error)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              if (form.missingFields.isNotEmpty)
                Text(
                  'Falta preencher: ${form.missingFields.join(', ')}.',
                  style: AppFonts.body(13, color: AppColors.textMuted),
                ),
              OutlinedButton(
                onPressed: form.submitting ? null : _cancel,
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: form.isValid && !form.submitting
                    ? () => _save(form)
                    : null,
                child: form.submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          semanticsLabel: 'Salvando',
                        ),
                      )
                    : const Text('Salvar anotação'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Arquivos ligados": removable chips plus autocomplete.
class _FilesInput extends StatefulWidget {
  const _FilesInput({required this.form});

  final NoteFormProvider form;

  @override
  State<_FilesInput> createState() => _FilesInputState();
}

class _FilesInputState extends State<_FilesInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    final paths = context.read<SessionPaths>();
    List<String> suggest(String text) =>
        paths.suggest(text, exclude: form.files.toSet());
    final error = form.visibleErrorFor(NoteField.files);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChipBox(
          hasError: error != null,
          children: [
            for (final f in form.files)
              Tooltip(
                message: f,
                child: RemovableChip(
                  label: fileNameOf(f),
                  mono: true,
                  removeLabel: 'Remover arquivo ${fileNameOf(f)}',
                  onRemove: () => form.removeFile(f),
                ),
              ),
            SizedBox(
              width: 320,
              child: RawAutocomplete<String>(
                textEditingController: _controller,
                focusNode: _focus,
                // Paths seen in searches and histories during the session.
                optionsBuilder: (value) => suggest(value.text),
                displayStringForOption: fileNameOf,
                onSelected: (path) {
                  form.addFile(path);
                  _controller.clear();
                },
                fieldViewBuilder: (context, controller, focus, onSubmit) {
                  return TextField(
                    controller: controller,
                    focusNode: focus,
                    onSubmitted: (text) {
                      final typed = text.trim();
                      if (typed.isNotEmpty && suggest(typed).isEmpty) {
                        // No suggestion: accept the free-typed path.
                        form.addFile(typed);
                        controller.clear();
                        focus.requestFocus();
                      } else {
                        onSubmit();
                      }
                    },
                    onTapOutside: (_) => form.touch(NoteField.files),
                    style: AppFonts.body(14),
                    decoration: InputDecoration(
                      hintText: '+ Adicionar arquivo',
                      hintStyle: AppFonts.body(13, weight: FontWeight.w600,
                          color: AppColors.cyanText),
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  );
                },
                optionsViewBuilder: (context, onSelected, options) =>
                    _FileOptions(options: options, onSelected: onSelected),
              ),
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(error,
                style: AppFonts.body(12, color: AppColors.error)),
          ),
      ],
    );
  }
}

class _FileOptions extends StatelessWidget {
  const _FileOptions({required this.options, required this.onSelected});

  final Iterable<String> options;
  final AutocompleteOnSelected<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final highlighted = AutocompleteHighlightedOption.of(context);
    final list = options.toList();
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(10),
        color: AppColors.paper,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300, maxWidth: 560),
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 6),
            shrinkWrap: true,
            itemCount: list.length,
            itemBuilder: (context, i) {
              final path = list[i];
              return ListTile(
                dense: true,
                selected: i == highlighted,
                selectedTileColor: AppColors.cyanSoft,
                onTap: () => onSelected(path),
                title: Text(fileNameOf(path),
                    style: AppFonts.mono(13, weight: FontWeight.w600,
                        color: AppColors.navy)),
                subtitle: Text(path, style: AppFonts.mono(11),
                    overflow: TextOverflow.ellipsis),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A box that looks like a field and holds chips and an input.
class _ChipBox extends StatelessWidget {
  const _ChipBox({required this.children, this.hasError = false});

  final List<Widget> children;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasError ? AppColors.error : AppColors.inputBorder,
          width: 1.5,
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

/// Field label (with * on required fields), field and help text.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.required = false,
    this.helper,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: required ? '$label, obrigatório' : label,
            excludeSemantics: true,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                text: label,
                style: AppFonts.body(14, weight: FontWeight.w700,
                    color: AppColors.navy),
              ),
              if (required)
                TextSpan(
                  text: ' *',
                  style: AppFonts.body(14, weight: FontWeight.w700,
                      color: AppColors.cyanText),
                ),
            ])),
          ),
          const SizedBox(height: 8),
          child,
          if (helper != null) ...[
            const SizedBox(height: 6),
            Text(helper!,
                style: AppFonts.body(12, color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- side column

class _SideColumn extends StatelessWidget {
  const _SideColumn();

  @override
  Widget build(BuildContext context) {
    final form = context.watch<NoteFormProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(
          'Prévia na busca',
          subtitle: 'Assim a anotação vai aparecer nos resultados.',
        ),
        const SizedBox(height: 16),
        Semantics(
          label: 'Prévia',
          child: ResultCard(result: form.preview, compact: true),
        ),
        const SizedBox(height: 28),
        Panel(
          color: AppColors.mist,
          borderColor: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Para uma boa anotação', size: 16),
              const SizedBox(height: 14),
              for (final tip in const [
                'Explique o porquê da regra, não só o quê.',
                'Ligue ao arquivo certo: ela entra na linha do tempo dele.',
                'Defina uma data de revisão para manter o conteúdo atual.',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 7, right: 12),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.cyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Text(tip, style: AppFonts.body(14)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Panel(
          color: AppColors.navyDeep,
          borderColor: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Campos enviados no POST /notes',
                  style: AppFonts.body(13, weight: FontWeight.w700,
                      color: AppColors.navbarMuted)),
              const SizedBox(height: 14),
              for (final line in const [
                'title · body',
                'files[] · tags[]',
                'author · reviewDate',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(line,
                      style: AppFonts.mono(14, weight: FontWeight.w500,
                          color: AppColors.paper)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
