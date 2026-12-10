import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models/history.dart';
import 'panel.dart';

/// Barra horizontal proporcional (trilho cinza + preenchimento ciano).
class ProportionBar extends StatelessWidget {
  const ProportionBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          children: [
            Container(color: AppColors.commitSoft),
            FractionallySizedBox(
              widthFactor: fraction.clamp(0.0, 1.0),
              child: Container(color: AppColors.cyan),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar circular com as iniciais.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.colorIndex = 0});

  final String name;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 20,
        backgroundColor:
            AppColors.avatars[colorIndex % AppColors.avatars.length],
        child: Text(
          initialsOf(name),
          style: AppFonts.body(14, weight: FontWeight.w700,
              color: AppColors.paper),
        ),
      ),
    );
  }
}

/// Uma linha de "Quem conhece este arquivo".
class ExpertBar extends StatelessWidget {
  const ExpertBar({
    super.key,
    required this.expert,
    required this.maxCommits,
    this.colorIndex = 0,
  });

  final Expert expert;
  final int maxCommits;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    final commits = plural(expert.commits, 'commit', 'commits');
    return MergeSemantics(
      child: Row(
        children: [
          InitialsAvatar(name: expert.author, colorIndex: colorIndex),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(expert.author,
                          style: AppFonts.body(15, weight: FontWeight.w700,
                              color: AppColors.navy),
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text(commits,
                        style: AppFonts.body(13, weight: FontWeight.w500,
                            color: AppColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 6),
                ExcludeSemantics(
                  child: ProportionBar(
                    fraction: maxCommits == 0
                        ? 0
                        : expert.commits / maxCommits,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Painel "Quem conhece este arquivo".
class ExpertsPanel extends StatelessWidget {
  const ExpertsPanel({super.key, required this.experts, this.limit = 5});

  final List<Expert> experts;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final shown = experts.take(limit).toList();
    final max = shown.isEmpty ? 0 : shown.first.commits;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            'Quem conhece este arquivo',
            subtitle: 'Quem mais mexeu: a quem perguntar',
          ),
          const SizedBox(height: 20),
          if (shown.isEmpty)
            Text('Ainda sem commits neste arquivo.',
                style: AppFonts.body(14, color: AppColors.textMuted)),
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            ExpertBar(expert: shown[i], maxCommits: max, colorIndex: i),
          ],
        ],
      ),
    );
  }
}
