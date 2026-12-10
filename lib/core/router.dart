import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/screens/file_screen.dart';
import '../ui/screens/note_form_screen.dart';
import '../ui/screens/search_screen.dart';
import '../ui/shell/app_shell.dart';

/// Caminhos e construtores de URL das telas.
class Routes {
  Routes._();

  static const search = '/';
  static const file = '/arquivo';
  static const note = '/anotacao/nova';

  static String searchWith(String query) {
    final q = query.trim();
    return q.isEmpty
        ? search
        : Uri(path: search, queryParameters: {'q': q}).toString();
  }

  static String fileWith(String path) =>
      Uri(path: file, queryParameters: {'path': path}).toString();

  static String newNote([String? path]) => path == null || path.isEmpty
      ? note
      : Uri(path: note, queryParameters: {'path': path}).toString();
}

/// Última busca feita, para "Voltar aos resultados" e o link "Buscar".
final lastSearchQuery = ValueNotifier<String>('');

GoRouter createRouter({String initialLocation = Routes.search}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: Routes.search,
              pageBuilder: (context, state) => NoTransitionPage(
                child: SearchScreen(
                  query: state.uri.queryParameters['q'] ?? '',
                ),
              ),
            ),
            GoRoute(
              path: Routes.file,
              pageBuilder: (context, state) {
                final path = state.uri.queryParameters['path'] ?? '';
                return NoTransitionPage(
                  key: ValueKey('file:$path'),
                  child: FileScreen(key: ValueKey(path), path: path),
                );
              },
            ),
            GoRoute(
              path: Routes.note,
              pageBuilder: (context, state) => NoTransitionPage(
                key: state.pageKey,
                child: NoteFormScreen(
                  initialPath: state.uri.queryParameters['path'],
                ),
              ),
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => AppShell(
        location: state.uri.path,
        child: const _NotFound(),
      ),
    );

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Página não encontrada.'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go(Routes.search),
            child: const Text('Ir para a busca'),
          ),
        ],
      ),
    );
  }
}
