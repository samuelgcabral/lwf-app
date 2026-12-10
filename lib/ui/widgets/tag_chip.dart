import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';

/// Pílula arredondada genérica (ticket, contagens, datas).
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.background = AppColors.mist,
    this.foreground = AppColors.cyanText,
    this.borderColor,
    this.icon,
    this.mono = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final IconData? icon;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final style = mono
        ? AppFonts.mono(12, weight: FontWeight.w600, color: foreground)
        : AppFonts.body(12, weight: FontWeight.w600, color: foreground);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(child: Icon(icon, size: 13, color: foreground)),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

/// Tag `#assunto`, opcionalmente removível.
class TagChip extends StatelessWidget {
  const TagChip(this.tag, {super.key, this.onRemove});

  final String tag;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return RemovableChip(
      label: '#$tag',
      onRemove: onRemove,
      removeLabel: 'Remover tag $tag',
      background: AppColors.cyanSoft,
      foreground: AppColors.cyanText,
    );
  }
}

/// Chip com botão de remover acessível por teclado.
class RemovableChip extends StatelessWidget {
  const RemovableChip({
    super.key,
    required this.label,
    required this.removeLabel,
    this.onRemove,
    this.background = AppColors.commitSoft,
    this.foreground = AppColors.navy,
    this.mono = false,
  });

  final String label;
  final String removeLabel;
  final VoidCallback? onRemove;
  final Color background;
  final Color foreground;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final style = mono
        ? AppFonts.mono(12, weight: FontWeight.w600, color: foreground)
        : AppFonts.body(12, weight: FontWeight.w700, color: foreground);
    return Container(
      padding: EdgeInsets.only(left: 12, right: onRemove == null ? 12 : 2),
      height: 28,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              tooltip: removeLabel,
              icon: Icon(Icons.close, size: 14, color: foreground),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 26, height: 26),
            ),
        ],
      ),
    );
  }
}

/// "Revisar até DD/MM/AAAA". Fica em âmbar quando a data já passou.
class ReviewPill extends StatelessWidget {
  const ReviewPill(this.date, {super.key, this.outlined = false});

  final DateTime date;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final overdue = dateOnly(date).isBefore(dateOnly(DateTime.now()));
    if (overdue) {
      return Pill(
        'Revisão vencida em ${formatDate(date)}',
        icon: Icons.schedule,
        background: AppColors.warningSoft,
        foreground: AppColors.warning,
      );
    }
    return Pill(
      'Revisar até ${formatDate(date)}',
      background: outlined ? AppColors.paper : AppColors.mist,
      borderColor: outlined ? AppColors.cyan : null,
    );
  }
}
