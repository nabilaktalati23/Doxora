/// Names for the documents a tool makes.
abstract final class ToolNaming {
  /// [wanted] if no document has it, else the first of "wanted (2)",
  /// "wanted (3)"… that is free. The comparison ignores case; [taken] holds the
  /// titles in the library and the ones already given in this run.
  static String uniqueTitle(String wanted, Set<String> taken) {
    final lower = taken.map((t) => t.toLowerCase()).toSet();
    var candidate = wanted;
    var n = 2;
    while (lower.contains(candidate.toLowerCase())) {
      candidate = '$wanted ($n)';
      n++;
    }
    return candidate;
  }
}
