import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Link de texto em Ciano Texto, focável por teclado (Tab + Enter),
/// com destaque visível no foco.
class LinkText extends StatelessWidget {
  const LinkText(
    this.label, {
    super.key,
    required this.onTap,
    this.leadingIcon,
    this.trailingIcon,
    this.size = 14,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.textMuted : AppColors.cyanText;
    final style = AppFonts.body(size, weight: FontWeight.w700, color: color);
    return Semantics(
      link: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        focusColor: AppColors.cyan.withValues(alpha: 0.22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: size + 4, color: color),
                const SizedBox(width: 6),
              ],
              Flexible(child: Text(label, style: style)),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                Icon(trailingIcon, size: size + 4, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
