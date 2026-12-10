import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Caixa branca com borda suave, sem sombra pesada.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color = AppColors.paper,
    this.borderColor = AppColors.border,
    this.borderWidth = 1,
    this.radius = AppSizes.panelRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;
  final double borderWidth;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // Material (e não Container) para que hover, foco e ripple de
    // ListTile/InkWell internos fiquem visíveis sobre o fundo.
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Centraliza o conteúdo na largura máxima de 1440 px, com margens laterais.
class PageContainer extends StatelessWidget {
  const PageContainer({super.key, required this.child, this.vertical = 0});

  final Widget child;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.pagePaddingOf(context),
            vertical: vertical,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Título de seção em Montserrat ExtraBold.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.size = 17, this.subtitle});

  final String text;
  final double size;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(text, style: AppFonts.heading(size)),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppFonts.body(13, color: AppColors.textMuted)),
        ],
      ],
    );
  }
}
