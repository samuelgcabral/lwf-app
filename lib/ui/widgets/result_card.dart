import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models/search_result.dart';
import 'highlighted_text.dart';
import 'link_text.dart';
import 'tag_chip.dart';
import 'type_badge.dart';

/// Card of one search result (commit, file or note).
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.result,
    this.onOpenFile,
    this.query = '',
    this.compact = false,
  });

  final SearchResult result;

  /// Searched text, highlighted on the client when the snippet has no
  /// `<mark>`.
  final String query;

  /// Opens the file page. `null` hides the link.
  final VoidCallback? onOpenFile;
  final bool compact;

  String get _meta {
    final r = result;
    final date = r.date == null ? null : formatDate(r.date!);
    return switch (r.type) {
      ResultType.commit => [
          r.author,
          ?date,
          if (r.hash != null) r.hash!,
        ].join(' · '),
      ResultType.file => [
          if (r.commits != null) plural(r.commits!, 'commit', 'commits'),
          if (date != null) 'última alteração em $date',
        ].join(' · '),
      ResultType.note => [r.author, ?date].join(' · '),
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final pill = switch (r.type) {
      ResultType.note when r.noteReviewDate != null =>
        ReviewPill(r.noteReviewDate!),
      ResultType.commit when r.ticket != null => Pill(r.ticket!),
      _ => null,
    };

    return Container(
      padding: EdgeInsets.fromLTRB(24, 16, 24, compact ? 14 : 16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TypeBadge(r.type),
              if (_meta.isNotEmpty)
                Text(_meta,
                    style: AppFonts.body(13, color: AppColors.textMuted)),
              ?pill,
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              r.title,
              style: AppFonts.body(18, weight: FontWeight.w700,
                  color: AppColors.navy),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 6),
          HighlightedText(r.snippet, query: query),
          if (r.type == ResultType.note && r.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [for (final t in r.tags) TagChip(t)],
            ),
          ],
          const SizedBox(height: 10),
          _Footer(result: r, onOpenFile: onOpenFile),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.result, this.onOpenFile});

  final SearchResult result;
  final VoidCallback? onOpenFile;

  @override
  Widget build(BuildContext context) {
    final r = result;
    // For files the path is already in the snippet, so it is not repeated.
    final pathText = r.type == ResultType.file ? null : r.path;
    final link = r.path.isEmpty || onOpenFile == null
        ? null
        : LinkText(
            'Ver histórico do arquivo',
            onTap: onOpenFile,
            size: 13,
            trailingIcon: Icons.arrow_forward,
            semanticLabel: 'Ver histórico do arquivo ${fileNameOf(r.path)}',
          );

    return LayoutBuilder(builder: (context, c) {
      final pathWidget = pathText == null || pathText.isEmpty
          ? const SizedBox.shrink()
          : Text(
              pathText,
              style: AppFonts.mono(12),
              overflow: TextOverflow.ellipsis,
            );
      if (c.maxWidth < 560) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [pathWidget, ?link],
        );
      }
      return Row(
        children: [
          Expanded(child: pathWidget),
          ?link,
        ],
      );
    });
  }
}
