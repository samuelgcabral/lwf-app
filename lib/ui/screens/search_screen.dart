import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router.dart';
import '../../core/theme.dart';
import '../../state/load_status.dart';
import '../../state/search_provider.dart';
import '../widgets/filter_panel.dart';
import '../widgets/link_text.dart';
import '../widgets/panel.dart';
import '../widgets/result_card.dart';
import '../widgets/states.dart';

/// Tela 1: busca e resultados. A consulta vem da URL (`/?q=`).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.query});

  final String query;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.query);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _syncWithUrl();
  }

  @override
  void didUpdateWidget(SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      _controller.text = widget.query;
      _syncWithUrl();
    }
  }

  void _syncWithUrl() {
    lastSearchQuery.value = widget.query;
    // Após o frame: notificar durante o build não é permitido.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SearchProvider>().search(widget.query);
    });
  }

  void _submit([String? value]) {
    final q = (value ?? _controller.text).trim();
    if (q.isEmpty) {
      _focus.requestFocus();
      return;
    }
    context.go(Routes.searchWith(q));
    // Repetir a mesma busca também recarrega (útil depois de um erro).
    if (q == widget.query) {
      context.read<SearchProvider>().search(q, force: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = AppSizes.isCompact(context);
    return Scaffold(
      drawer: compact
          ? const Drawer(
              width: 320,
              child: SafeArea(child: FilterPanel(inDrawer: true)),
            )
          : null,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(
              controller: _controller,
              focusNode: _focus,
              onSubmit: _submit,
              autofocus: widget.query.isEmpty,
            ),
            PageContainer(
              vertical: compact ? 20 : 30,
              child: const _Body(),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ topo

class _Hero extends StatelessWidget {
  const _Hero({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.autofocus,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String?> onSubmit;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final compact = AppSizes.isCompact(context);
    final title = Semantics(
      header: true,
      child: Text(
        'Encontre a regra, a decisão e quem conhece',
        style: AppFonts.heading(compact ? 22 : 28),
      ),
    );

    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      textInputAction: TextInputAction.search,
      onSubmitted: onSubmit,
      style: AppFonts.body(20, weight: FontWeight.w500),
      cursorColor: AppColors.cyan,
      decoration: InputDecoration(
        hintText: 'Busque por regra, arquivo, ticket ou autor',
        hintStyle: AppFonts.body(18, color: AppColors.placeholder),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 18, right: 10),
          child: Icon(Icons.search, color: AppColors.cyanText, size: 26),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 20),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.cyan, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.cyanText, width: 3),
        ),
      ),
    );

    final button = SizedBox(
      height: 64,
      width: compact ? double.infinity : 174,
      child: FilledButton(
        onPressed: () => onSubmit(null),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: AppFonts.body(17, weight: FontWeight.w700),
        ),
        child: const Text('Buscar'),
      ),
    );

    return Container(
      color: AppColors.mist,
      child: PageContainer(
        vertical: compact ? 24 : 34,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact) ...[
              title,
              const SizedBox(height: 8),
              const _IndexStatus(),
            ] else
              Row(
                children: [
                  Expanded(child: title),
                  const _IndexStatus(),
                ],
              ),
            const SizedBox(height: 22),
            if (compact) ...[
              field,
              const SizedBox(height: 10),
              button,
            ] else
              Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 16),
                  button,
                ],
              ),
            const SizedBox(height: 14),
            Text(
              'Dica: pesquise por termo de negócio, nome de arquivo, '
              'ticket (#128) ou autor.',
              style: AppFonts.body(13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexStatus extends StatelessWidget {
  const _IndexStatus();

  @override
  Widget build(BuildContext context) {
    final at = context.select<SearchProvider, DateTime?>((p) => p.indexedAt);
    if (at == null) return const SizedBox.shrink();
    final minutes = DateTime.now().difference(at).inMinutes;
    final label = minutes < 1
        ? 'Índice atualizado agora'
        : minutes < 60
            ? 'Índice atualizado há $minutes min'
            : 'Índice atualizado há ${minutes ~/ 60} h';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: AppColors.cyan,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(label,
            style: AppFonts.body(14, weight: FontWeight.w500,
                color: AppColors.cyanText)),
      ],
    );
  }
}

// ----------------------------------------------------------- resultados

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SearchProvider>();
    final compact = AppSizes.isCompact(context);

    final Widget results = switch (p.status) {
      LoadStatus.idle => const _Suggestions(),
      LoadStatus.loading => const LoadingList(),
      LoadStatus.error => ErrorState(
          message: p.errorMessage ?? genericErrorMessage,
          onRetry: p.retry,
        ),
      LoadStatus.empty => StateMessage(
          icon: Icons.search_off,
          title: 'Nada encontrado',
          message: 'Nada encontrado para “${p.query}”. Tente outro termo '
              'ou crie uma anotação com essa regra.',
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go(Routes.newNote()),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Criar anotação'),
            ),
          ],
        ),
      LoadStatus.success => const _ResultList(),
    };

    final showFilters =
        p.status == LoadStatus.success || p.status == LoadStatus.loading;

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p.status == LoadStatus.success) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.tune, size: 18),
                label: Text(p.hasActiveFilters
                    ? 'Filtros (ativos)'
                    : 'Filtrar resultados'),
              ),
            ),
            const SizedBox(height: 16),
          ],
          results,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showFilters) ...[
          SizedBox(
            width: 270,
            child: p.status == LoadStatus.loading
                ? const _FilterSkeleton()
                : const FilterPanel(),
          ),
          const SizedBox(width: 40),
        ],
        Expanded(child: results),
      ],
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SearchProvider>();
    final filtered = p.filtered;
    final visible = p.visible;
    final compact = AppSizes.isCompact(context);

    final heading = Semantics(
      header: true,
      liveRegion: true,
      child: Text(
        '${filtered.length} '
        '${filtered.length == 1 ? 'resultado' : 'resultados'} '
        'para “${p.query}”',
        style: AppFonts.heading(compact ? 18 : 20),
      ),
    );

    final sort = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Ordenar:',
            style: AppFonts.body(14, color: AppColors.textMuted)),
        const SizedBox(width: 4),
        DropdownButtonHideUnderline(
          child: DropdownButton<SortOrder>(
            value: p.sort,
            style: AppFonts.body(14, weight: FontWeight.w700,
                color: AppColors.navy),
            borderRadius: BorderRadius.circular(10),
            focusColor: AppColors.cyanSoft,
            items: [
              for (final s in SortOrder.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (v) => p.setSort(v ?? SortOrder.relevance),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          spacing: 16,
          children: [heading, sort],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          StateMessage(
            icon: Icons.filter_alt_off_outlined,
            title: 'Nenhum resultado com estes filtros',
            message: 'A busca encontrou ${p.totalCount} itens, mas nenhum '
                'passa pelos filtros escolhidos.',
            actions: [
              OutlinedButton(
                onPressed: p.clearFilters,
                child: const Text('Limpar filtros'),
              ),
            ],
          ),
        for (final r in visible) ...[
          ResultCard(
            result: r,
            onOpenFile: r.path.isEmpty
                ? null
                : () => context.go(Routes.fileWith(r.path)),
          ),
          const SizedBox(height: 14),
        ],
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  'Mostrando ${visible.length} de ${filtered.length}',
                  style: AppFonts.body(14, weight: FontWeight.w600,
                      color: AppColors.textMuted),
                ),
                if (visible.length < filtered.length) ...[
                  Text(' · ',
                      style: AppFonts.body(14, color: AppColors.textMuted)),
                  LinkText('Carregar mais resultados', onTap: p.loadMore),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _FilterSkeleton extends StatelessWidget {
  const _FilterSkeleton();

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 150, height: 18),
          const SizedBox(height: 28),
          for (var i = 0; i < 7; i++) ...const [
            SkeletonBox(height: 16),
            SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}

/// Estado inicial, sem busca: atalhos para a demo.
class _Suggestions extends StatelessWidget {
  const _Suggestions();

  static const _examples = [
    'agendamento',
    'remarcação',
    'vacina',
    '#128',
    'Ana Ribeiro',
  ];

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: AppColors.mist,
      borderColor: null,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            'Por onde começar',
            subtitle: 'Exemplos de busca no histórico do clinica-vet:',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final e in _examples)
                ActionChip(
                  label: Text(e),
                  labelStyle: AppFonts.body(14, weight: FontWeight.w600,
                      color: AppColors.cyanText),
                  backgroundColor: AppColors.paper,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  onPressed: () => context.go(Routes.searchWith(e)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
