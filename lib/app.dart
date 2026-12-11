import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/router.dart';
import 'core/repo_info.dart';
import 'core/theme.dart';
import 'data/mock/mock_data.dart';
import 'data/repositories/http_libwiki_repository.dart';
import 'data/repositories/libwiki_repository.dart';
import 'data/repositories/mock_libwiki_repository.dart';
import 'state/search_provider.dart';
import 'state/session_paths.dart';

/// Picks the data source from the `USE_MOCK` build variable.
LibwikiRepository createRepository() =>
    useMock ? MockLibwikiRepository() : HttpLibwikiRepository(apiUrl: apiUrl);

class LibWikiApp extends StatefulWidget {
  const LibWikiApp({super.key, this.repository, this.initialLocation});

  /// Injectable in tests. Default: [createRepository].
  final LibwikiRepository? repository;
  final String? initialLocation;

  @override
  State<LibWikiApp> createState() => _LibWikiAppState();
}

class _LibWikiAppState extends State<LibWikiApp> {
  late final LibwikiRepository _repo =
      widget.repository ?? createRepository();
  late final SessionPaths _paths = SessionPaths(
    // The mock search only gives `url` for file items; elsewhere, build the
    // placeholder link so "Abrir no repositório" works in the demo.
    fallbackUrl: _repo is MockLibwikiRepository ? mockRepoFileUrl : null,
  );
  late final GoRouter _router = createRouter(
    initialLocation: widget.initialLocation ?? Routes.search,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LibwikiRepository>.value(value: _repo),
        Provider<SessionPaths>.value(value: _paths),
        // The API returns neither the repository name nor example searches:
        // the mock brings its own, the real API uses core/config.dart.
        Provider<RepoInfo>.value(
          value: _repo is MockLibwikiRepository
              ? mockRepoInfo
              : const RepoInfo(
                  name: repoName,
                  exampleSearches: exampleSearches,
                ),
        ),
        ChangeNotifierProvider(
          create: (_) => SearchProvider(_repo, sessionPaths: _paths),
        ),
      ],
      child: MaterialApp.router(
        title: 'LibWiki',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    );
  }
}
