/// What the UI knows about the indexed repository.
///
/// The API has no endpoint for the repository name or for example searches,
/// so with the real API this is empty and the UI hides those parts. The mock
/// provides values that match its sample data.
class RepoInfo {
  const RepoInfo({this.name, this.exampleSearches = const []});

  /// Nothing known (real API).
  static const unknown = RepoInfo();

  /// Repository name for the navbar pill and the breadcrumb.
  final String? name;

  /// Search terms offered as shortcuts before the first search.
  final List<String> exampleSearches;
}
