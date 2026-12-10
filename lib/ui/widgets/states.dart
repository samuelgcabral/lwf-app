import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Bloco cinza animado usado nos esqueletos de carregamento.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 6,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.skeleton,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Esqueleto de um card de resultado / item da linha do tempo.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height = 138});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SkeletonBox(width: 80, height: 22),
            SizedBox(width: 16),
            SkeletonBox(width: 180),
          ]),
          SizedBox(height: 16),
          SkeletonBox(width: 420, height: 18),
          SizedBox(height: 12),
          SkeletonBox(width: 620),
        ],
      ),
    );
  }
}

/// Lista de esqueletos, anunciada a leitores de tela como "Carregando".
class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.count = 4, this.itemHeight = 138});

  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carregando',
      liveRegion: true,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            SkeletonCard(height: itemHeight),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

/// Mensagem centralizada para estados vazio e de erro.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        decoration: BoxDecoration(
          color: isError ? AppColors.errorSoft : AppColors.mist,
          borderRadius: BorderRadius.circular(AppSizes.panelRadius),
        ),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                size: 40,
                color: isError ? AppColors.error : AppColors.cyanText,
              ),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center, style: AppFonts.heading(18)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppFonts.body(15, color: AppColors.textMuted),
              ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return StateMessage(
      icon: Icons.cloud_off_outlined,
      title: 'Não deu para carregar',
      message: message,
      isError: true,
      actions: [
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Tentar de novo'),
        ),
      ],
    );
  }
}
