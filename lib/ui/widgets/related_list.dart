import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/related.dart';
import 'expert_bar.dart';
import 'panel.dart';

/// Painel "Costuma mudar junto". Cada caminho abre a página daquele arquivo.
class RelatedList extends StatelessWidget {
  const RelatedList({super.key, required this.related, required this.onOpen});

  final List<RelatedFile> related;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final max = related.isEmpty ? 0 : related.first.timesChangedTogether;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            'Costuma mudar junto',
            subtitle: 'Arquivos alterados nos mesmos commits',
          ),
          const SizedBox(height: 16),
          if (related.isEmpty)
            Text('Nenhum arquivo mudou junto com este.',
                style: AppFonts.body(14, color: AppColors.textMuted)),
          for (final r in related)
            Semantics(
              link: true,
              label: '${r.fileName}, mudou junto ${r.timesChangedTogether} '
                  'vezes. Abrir histórico.',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => onOpen(r.path),
                borderRadius: BorderRadius.circular(8),
                child: Tooltip(
                  message: r.path,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.fileName,
                                style: AppFonts.mono(14,
                                    weight: FontWeight.w600,
                                    color: AppColors.cyanText),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text('${r.timesChangedTogether}×',
                                style: AppFonts.body(13,
                                    weight: FontWeight.w700,
                                    color: AppColors.navy)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ProportionBar(
                          fraction: max == 0
                              ? 0
                              : r.timesChangedTogether / max,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Pista de impacto: não garante dependência.',
            style: AppFonts.body(12, color: AppColors.textMuted,
                style: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}
