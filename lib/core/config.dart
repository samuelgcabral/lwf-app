/// Configuração central do LibWiki.
///
/// Para trocar os dados mockados pela API real, mude [useMock] para `false`
/// e rode com `--dart-define=API_BASE_URL=https://sua-api`.
library;

/// `true`: usa [MockLibwikiRepository]. `false`: usa a API HTTP.
const bool useMock = true;

/// Endereço da API. Configurável em tempo de build/execução:
/// `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080`
const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8080',
);

/// Repositório indexado (MVP: um único repositório).
const String repoName = 'clinica-vet';

/// Total de commits exibido na pílula da navbar.
/// TODO(api): vir de um endpoint de status quando existir.
const int repoCommitCount = 912;

/// Endereço web do repositório, usado em "Abrir no repositório".
const String repoWebUrl = 'https://repo.exemplo/clinica-vet';

String repoFileUrl(String path) => '$repoWebUrl/blob/main/$path';
String repoCommitUrl(String hash) => '$repoWebUrl/commit/$hash';
