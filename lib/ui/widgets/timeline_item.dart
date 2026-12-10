import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models/history.dart';
import '../../data/models/search_result.dart';
import 'tag_chip.dart';
import 'type_badge.dart';

/// Item da linha do tempo vertical: marcador, data e card.
/// Anotações: card Névoa com borda ciano. Commits: card branco.
class TimelineItem extends StatelessWidget {
  const TimelineItem({
    super.key,
    required this.entry,
    this.isFirst = false,
    this.isLast = false,
    this.compact = false,
  });

  final HistoryEntry entry;
  final bool isFirst;
  final bool isLast;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final date = entry.date == null ? '' : formatDate(entry.date!);
    final card = entry.isNote ? _NoteCard(entry) : _CommitCard(entry);

    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateLabel(date),
            const SizedBox(height: 6),
            card,
          ],
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 72,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: isFirst ? 22 : 0,
                  bottom: isLast ? null : 0,
                  height: isLast ? 22 : null,
                  child: Container(width: 2, color: AppColors.border),
                ),
                Positioned(top: 14, child: _Marker(isNote: entry.isNote)),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _DateLabel(date),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: card,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateLabel extends StatelessWidget {
  const _DateLabel(this.date);

  final String date;

  @override
  Widget build(BuildContext context) => Text(
        date,
        style: AppFonts.body(13, weight: FontWeight.w700,
            color: AppColors.textMuted),
      );
}

class _Marker extends StatelessWidget {
  const _Marker({required this.isNote});

  final bool isNote;

  @override
  Widget build(BuildContext context) {
    if (isNote) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: AppColors.cyan,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: AppColors.paper,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.navy, width: 3),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.entry);

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.cyan, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const TypeBadge(ResultType.note),
              Text(entry.author,
                  style: AppFonts.body(13, color: AppColors.textMuted)),
              if (entry.reviewDate != null)
                ReviewPill(entry.reviewDate!, outlined: true),
            ],
          ),
          const SizedBox(height: 10),
          Text(entry.headline,
              style: AppFonts.body(17, weight: FontWeight.w700,
                  color: AppColors.navy)),
          if (entry.body != null && entry.body!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(entry.body!,
                style: AppFonts.body(14, color: AppColors.textMuted)),
          ],
          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [for (final t in entry.tags) TagChip(t)],
            ),
          ],
        ],
      ),
    );
  }
}

class _CommitCard extends StatelessWidget {
  const _CommitCard(this.entry);

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final meta = [entry.author, ?entry.hash].join(' · ');
    final stats = entry.filesChanged == null
        ? null
        : '${plural(entry.filesChanged!, 'arquivo alterado', 'arquivos alterados')}'
            '  +${entry.additions ?? 0}  −${entry.deletions ?? 0}';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TypeBadge(ResultType.commit),
              const SizedBox(width: 14),
              Expanded(
                child: Text(meta,
                    style: AppFonts.body(13, color: AppColors.textMuted),
                    overflow: TextOverflow.ellipsis),
              ),
              if (entry.ticket != null)
                Pill(entry.ticket!,
                    background: AppColors.commitSoft,
                    foreground: AppColors.navy),
            ],
          ),
          const SizedBox(height: 10),
          Text(entry.headline,
              style: AppFonts.body(17, weight: FontWeight.w700,
                  color: AppColors.navy)),
          if (stats != null) ...[
            const SizedBox(height: 8),
            Text(stats, style: AppFonts.mono(13)),
          ],
        ],
      ),
    );
  }
}
