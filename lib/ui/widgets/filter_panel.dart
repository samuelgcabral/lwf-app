import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/models/search_result.dart';
import '../../state/search_provider.dart';
import 'link_text.dart';
import 'panel.dart';

const _typeLabels = <ResultType?, String>{
  null: 'Todos',
  ResultType.commit: 'Commits',
  ResultType.file: 'Arquivos',
  ResultType.note: 'Anotações',
};

/// Painel lateral de filtros: Tipo, Autor e Período.
class FilterPanel extends StatefulWidget {
  const FilterPanel({super.key, this.inDrawer = false});

  final bool inDrawer;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  static const _authorsShown = 3;
  bool _allAuthors = false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SearchProvider>();
    final typeCounts = p.typeCounts;
    final authors = p.authorCounts;
    final shownAuthors =
        _allAuthors ? authors : authors.take(_authorsShown).toList();

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SectionTitle('Filtrar resultados', size: 16),
        const SizedBox(height: 22),
        const _GroupLabel('Tipo'),
        const SizedBox(height: 6),
        RadioGroup<ResultType?>(
          groupValue: p.typeFilter,
          onChanged: p.setType,
          child: Column(
            children: [
              for (final entry in _typeLabels.entries)
                _TypeOption(
                  type: entry.key,
                  label: entry.value,
                  count: typeCounts[entry.key] ?? 0,
                  selected: p.typeFilter == entry.key,
                  onTap: () => p.setType(entry.key),
                ),
            ],
          ),
        ),
        const _Divider(),
        const _GroupLabel('Autor'),
        const SizedBox(height: 6),
        if (authors.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Nenhum autor nestes resultados.',
                style: AppFonts.body(13, color: AppColors.textMuted)),
          ),
        for (final a in shownAuthors)
          CheckboxListTile(
            value: p.authorFilter.contains(a.key),
            onChanged: (_) => p.toggleAuthor(a.key),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(a.key, style: AppFonts.body(15, color: AppColors.navy)),
            secondary: _Count(a.value),
          ),
        if (authors.length > _authorsShown)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LinkText(
              _allAuthors ? 'Ver menos autores' : 'Ver mais autores',
              onTap: () => setState(() => _allAuthors = !_allAuthors),
            ),
          ),
        const _Divider(),
        const _GroupLabel('Período'),
        const SizedBox(height: 10),
        DropdownButtonFormField<PeriodFilter>(
          initialValue: p.period,
          isExpanded: true,
          key: ValueKey(p.period),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          style: AppFonts.body(15),
          items: [
            for (final period in PeriodFilter.values)
              DropdownMenuItem(value: period, child: Text(period.label)),
          ],
          onChanged: (v) => p.setPeriod(v ?? PeriodFilter.all),
        ),
        const SizedBox(height: 24),
        LinkText(
          'Limpar filtros',
          onTap: p.hasActiveFilters ? p.clearFilters : null,
        ),
      ],
    );

    if (widget.inDrawer) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: content,
      );
    }
    return Panel(padding: const EdgeInsets.all(24), child: content);
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.type,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final ResultType? type;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.cyanSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        canRequestFocus: false,
        child: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Row(
            children: [
              Radio<ResultType?>(
                value: type,
                activeColor: AppColors.cyanText,
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  label,
                  style: AppFonts.body(
                    15,
                    weight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: AppColors.navy,
                  ),
                ),
              ),
              _Count(count),
            ],
          ),
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value);

  final int value;

  @override
  Widget build(BuildContext context) => Text(
        '$value',
        style: AppFonts.body(14, weight: FontWeight.w500,
            color: AppColors.textMuted),
      );
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text,
            style: AppFonts.body(13, weight: FontWeight.w700,
                color: AppColors.textMuted)),
      );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Divider(height: 1, color: AppColors.border),
      );
}
