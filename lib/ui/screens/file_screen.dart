import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/repo_info.dart';
import '../../core/formatters.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../data/repositories/libwiki_repository.dart';
import '../../state/file_provider.dart';
import '../../state/load_status.dart';
import '../../state/session_paths.dart';
import '../widgets/expert_bar.dart';
import '../widgets/link_text.dart';
import '../widgets/panel.dart';
import '../widgets/related_list.dart';
import '../widgets/states.dart';
import '../widgets/tag_chip.dart';
import '../widgets/timeline_item.dart';

/// Screen 2: history of one file (`/arquivo?path=`).
class FileScreen extends StatelessWidget {
  const FileScreen({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) {
      return Scaffold(
        body: PageContainer(
          vertical: 40,
          child: StateMessage(
            icon: Icons.link_off,
            title: 'Arquivo não informado',
            message: 'Abra um arquivo a partir dos resultados da busca.',
            actions: [
              FilledButton(
                onPressed: () => context.go(Routes.search),
                child: const Text('Ir para a busca'),
              ),
            ],
          ),
        ),
      );
    }
    return ChangeNotifierProvider(
      create: (context) => FileProvider(
        context.read<LibwikiRepository>(),
        path,
        sessionPaths: context.read<SessionPaths>(),
      )..load(),
      child: const Scaffold(body: _FileView()),
    );
  }
}

class _FileView extends StatelessWidget {
  const _FileView();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FileProvider>();
    final compact = AppSizes.isCompact(context);

    final Widget timeline = switch (p.status) {
      LoadStatus.idle || LoadStatus.loading =>
        const LoadingList(count: 4, itemHeight: 112),
      LoadStatus.error => ErrorState(
          message: p.errorMessage ?? genericErrorMessage,
          onRetry: p.load,
        ),
      LoadStatus.empty => StateMessage(
          icon: Icons.history_toggle_off,
          title: 'Sem histórico ainda',
          message: 'Não encontramos commits nem anotações para este arquivo. '
              'Confira o caminho ou registre a primeira anotação.',
          actions: [
            FilledButton.icon(
              onPressed: () => context.go(Routes.newNote(p.path)),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Anotar este arquivo'),
            ),
          ],
        ),
      LoadStatus.success => const _Timeline(),
    };

    final side = p.status == LoadStatus.success
        ? Column(
            children: [
              ExpertsPanel(experts: p.history!.experts),
              const SizedBox(height: 24),
              RelatedList(
                related: p.related,
                onOpen: (path) => context.go(Routes.fileWith(path)),
              ),
            ],
          )
        : null;

    return SingleChildScrollView(
      child: PageContainer(
        vertical: compact ? 20 : 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TopLinks(),
            const SizedBox(height: 14),
            const _Header(),
            SizedBox(height: compact ? 28 : 40),
            if (compact) ...[
              timeline,
              if (side != null) ...[const SizedBox(height: 28), side],
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: timeline),
                  if (side != null) ...[
                    const SizedBox(width: 40),
                    SizedBox(width: 420, child: side),
                  ],
                ],
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _TopLinks extends StatelessWidget {
  const _TopLinks();

  @override
  Widget build(BuildContext context) {
    final path = context.read<FileProvider>().path;
    final repoName = context.read<RepoInfo>().name;
    final dirs = [?repoName, ...dirSegmentsOf(path)];
    final last = lastSearchQuery.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinkText(
          last.isEmpty ? 'Ir para a busca' : 'Voltar aos resultados',
          leadingIcon: Icons.arrow_back,
          onTap: () => context.go(Routes.searchWith(last)),
        ),
        if (dirs.isNotEmpty) ...[
          const SizedBox(height: 10),
          Semantics(
            label: 'Pasta: ${dirs.join(' / ')}',
            excludeSemantics: true,
            child: Text(
              '${dirs.join(' / ')} /',
              style: AppFonts.mono(13),
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  Future<void> _openRepo(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
    final ok = uri != null &&
        await launchUrl(uri, webOnlyWindowName: '_blank');
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o repositório.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FileProvider>();
    final compact = AppSizes.isCompact(context);
    final h = p.history;

    final chips = <Widget>[];
    if (p.status == LoadStatus.success && h != null) {
      Widget chip(String text) => Pill(text, foreground: AppColors.navy);
      chips.addAll([
        chip(plural(h.commitCount, 'commit', 'commits')),
        chip(plural(h.noteCount, 'anotação', 'anotações')),
        chip(plural(h.authorCount, 'autor', 'autores')),
        if (h.lastChange != null)
          chip('Última alteração em ${formatDate(h.lastChange!)}'),
      ]);
    } else if (p.status == LoadStatus.loading) {
      chips.addAll(const [
        SkeletonBox(width: 90, height: 24, radius: 12),
        SkeletonBox(width: 100, height: 24, radius: 12),
        SkeletonBox(width: 220, height: 24, radius: 12),
      ]);
    }

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(fileNameOf(p.path),
              style: AppFonts.heading(compact ? 22 : 28)),
        ),
        const SizedBox(height: 6),
        SelectableText(p.path, style: AppFonts.mono(13)),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ],
    );

    // `/history` has no `url`: use the one seen in a file search result.
    final url = context.read<SessionPaths>().urlFor(p.path);
    final buttons = [
      Tooltip(
        message: url ??
            'Link indisponível: busque o arquivo para obter o endereço.',
        child: OutlinedButton(
          onPressed: url == null ? null : () => _openRepo(context, url),
          child: const Text('Abrir no repositório'),
        ),
      ),
      FilledButton.icon(
        onPressed: () => context.go(Routes.newNote(p.path)),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Anotar este arquivo'),
      ),
    ];

    final icon = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.cyanSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.description_outlined,
          color: AppColors.cyanText, size: 32),
    );

    return Panel(
      padding: const EdgeInsets.all(24),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                info,
                const SizedBox(height: 18),
                Wrap(spacing: 12, runSpacing: 12, children: buttons),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: icon),
                const SizedBox(width: 24),
                Expanded(child: info),
                const SizedBox(width: 24),
                SizedBox(
                  width: 236,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      buttons[0],
                      const SizedBox(height: 10),
                      buttons[1],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FileProvider>();
    final compact = MediaQuery.sizeOf(context).width < 640;
    final entries = p.visibleEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Linha do tempo', size: 20),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tab in TimelineTab.values)
              _TabChip(
                label: tab.label,
                count: p.countFor(tab),
                selected: p.tab == tab,
                onTap: () => p.setTab(tab),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (entries.isEmpty)
          StateMessage(
            icon: Icons.inbox_outlined,
            title: p.tab == TimelineTab.notes
                ? 'Nenhuma anotação ainda'
                : 'Nenhum commit',
            message: p.tab == TimelineTab.notes
                ? 'Registre a regra ou decisão que só alguém da equipe sabe.'
                : 'Este arquivo ainda não tem commits indexados.',
          ),
        for (var i = 0; i < entries.length; i++)
          TimelineItem(
            entry: entries[i],
            isFirst: i == 0,
            isLast: i == entries.length - 1 && !p.hasMore,
            compact: compact,
          ),
        if (p.hasMore)
          Center(
            child: LinkText(
              p.tab == TimelineTab.notes
                  ? 'Carregar anotações mais antigas'
                  : 'Carregar commits mais antigos',
              onTap: p.loadMore,
            ),
          ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.cyanSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          focusColor: AppColors.cyan.withValues(alpha: 0.25),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: AppFonts.body(
                      14,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.navy : AppColors.textMuted,
                    )),
                const SizedBox(width: 10),
                Text('$count',
                    style: AppFonts.body(13, weight: FontWeight.w500,
                        color: AppColors.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
