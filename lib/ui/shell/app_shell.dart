import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/router.dart';
import '../../core/theme.dart';

/// Estrutura comum às três telas: navbar marinho + conteúdo.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _NavBar(location: location),
        Expanded(child: child),
      ],
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final compact = AppSizes.isCompact(context);
    final width = MediaQuery.sizeOf(context).width;
    final veryCompact = width < 600;
    final showRepoPill = width >= 1000;
    final onSearch = location == Routes.search;

    return Material(
      color: AppColors.navy,
      child: SizedBox(
        height: AppSizes.navbarHeight,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.pagePaddingOf(context),
              ),
              child: Row(
                children: [
                  _Logo(onTap: () => context.go(Routes.search)),
                  SizedBox(width: compact ? 16 : 56),
                  _NavLink(
                    label: 'Buscar',
                    active: onSearch,
                    onTap: () => context.go(Routes.searchWith(
                      lastSearchQuery.value,
                    )),
                  ),
                  const Spacer(),
                  if (showRepoPill) ...[
                    const _RepoPill(),
                    const SizedBox(width: 20),
                  ],
                  _NewNoteButton(iconOnly: veryCompact),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'LibWiki, página inicial',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        focusColor: AppColors.cyan.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo provisória: troque assets/logo_libwiki.svg pela oficial.
              SvgPicture.asset('assets/logo_libwiki.svg', height: 32),
              const SizedBox(width: 10),
              Text.rich(TextSpan(children: [
                TextSpan(
                  text: 'Lib',
                  style: AppFonts.heading(26, color: AppColors.paper),
                ),
                TextSpan(
                  text: 'Wiki',
                  style: AppFonts.heading(26, color: AppColors.cyan),
                ),
              ])),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        focusColor: AppColors.cyan.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppFonts.body(15, weight: FontWeight.w600,
                      color: AppColors.paper)),
              const SizedBox(height: 6),
              Container(
                width: 48,
                height: 3,
                decoration: BoxDecoration(
                  color: active ? AppColors.cyan : Colors.transparent,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RepoPill extends StatelessWidget {
  const _RepoPill();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Repositório $repoName, $repoCommitCount commits indexados',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.navyLight,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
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
            const SizedBox(width: 10),
            Text(repoName,
                style: AppFonts.body(14, weight: FontWeight.w600,
                    color: AppColors.paper)),
            const SizedBox(width: 6),
            Text('· $repoCommitCount commits',
                style: AppFonts.body(13, color: AppColors.navbarMuted)),
          ],
        ),
      ),
    );
  }
}

class _NewNoteButton extends StatelessWidget {
  const _NewNoteButton({required this.iconOnly});

  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.cyan,
      foregroundColor: AppColors.navy,
      padding: EdgeInsets.symmetric(horizontal: iconOnly ? 12 : 20,
          vertical: 14),
    );
    void open() => context.go(Routes.newNote());
    if (iconOnly) {
      return Tooltip(
        message: 'Nova anotação',
        child: FilledButton(
          onPressed: open,
          style: style,
          child: const Icon(Icons.add, semanticLabel: 'Nova anotação'),
        ),
      );
    }
    return FilledButton.icon(
      onPressed: open,
      style: style,
      icon: const Icon(Icons.add, size: 20),
      label: const Text('Nova anotação'),
    );
  }
}
