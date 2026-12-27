/// The name a merge proposes for its result.
abstract final class MergeNaming {
  static const String suffix = ' - Merged';

  /// The title of the first document followed by " - Merged".
  static String defaultTitle(String firstTitle) {
    final title = firstTitle.trim();
    return '${title.isEmpty ? 'Document' : title}$suffix';
  }
}
