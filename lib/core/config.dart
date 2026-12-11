/// Build-time configuration for LibWiki.
///
/// Both values come from `--dart-define`:
/// - `USE_MOCK` (default `false`): `false` calls the real Java backend,
///   `true` uses in-memory sample data.
/// - `API_URL` (default `http://localhost:8080`): backend base URL.
///
/// Example:
/// `flutter run -d chrome --dart-define=USE_MOCK=true` (sample data)
library;

/// Backend base URL. The DevOps pipeline sets it with this exact name.
const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8080');

/// `true`: `MockLibwikiRepository`. `false`: `HttpLibwikiRepository`.
const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);

/// Indexed repository (MVP: a single one). The API doesn't return its name,
/// so it is fixed here. Change it if the indexed repository changes.
const String repoName = 'spring-petclinic';

/// Search shortcuts on the start screen ("Por onde começar") with the real
/// API. The API has no endpoint for them, so pick terms that return results
/// in the indexed repository (checked against the API on 2026-12-10).
const List<String> exampleSearches = [
  'owner',
  'visit',
  'validation',
  'cache',
  'PetValidator',
  'Antoine Rey',
];

/// Placeholder web address of the mock repository, used by the mock data
/// to fill `url` fields.
const String mockRepoWebUrl = 'https://repo.exemplo/clinica-vet';

String mockRepoFileUrl(String path) => '$mockRepoWebUrl/blob/main/$path';
String mockRepoCommitUrl(String hash) => '$mockRepoWebUrl/commit/$hash';
