import 'package:document_app/core/utils/digits.dart';

/// A run of pages of a document, from [start] to [end] (1-based, both included).
class PageRange {
  const PageRange(this.start, this.end);

  final int start;
  final int end;

  int get length => end - start + 1;

  /// The page numbers, in order.
  List<int> get pages => [for (var n = start; n <= end; n++) n];

  bool overlaps(PageRange other) => start <= other.end && other.start <= end;

  @override
  bool operator ==(Object other) =>
      other is PageRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  /// As the person writes it: "5" or "8-12".
  @override
  String toString() => start == end ? '$start' : '$start-$end';
}

/// What is wrong with the ranges a person typed.
enum PageRangeProblemKind {
  /// Nothing, or only spaces.
  empty,

  /// Two commas in a row, or a comma at an end.
  emptyItem,

  /// A piece that is not a page or a range of pages.
  invalidItem,

  /// Page 0 (the first page is 1).
  zero,

  /// A range written backwards, such as 5-3.
  reversed,

  /// A page after the last page of the document.
  outOfRange,

  /// The same range twice.
  duplicate,

  /// Two ranges that have a page in common.
  overlap,
}

/// A problem with the ranges, with what it is about so that it can be said.
class PageRangeProblem {
  const PageRangeProblem(
    this.kind, {
    this.text = '',
    this.first,
    this.second,
    this.pageCount,
  });

  final PageRangeProblemKind kind;

  /// The piece as it was typed, for a problem about one piece.
  final String text;

  /// The ranges a duplicate or an overlap is about.
  final PageRange? first;
  final PageRange? second;

  /// The number of pages of the document, for an out-of-range page.
  final int? pageCount;

  @override
  String toString() => 'PageRangeProblem(${kind.name}, $text)';
}

/// The result of reading the ranges: the ranges, or the first problem found.
class PageRangesParse {
  const PageRangesParse.ok(this.ranges) : problem = null;

  const PageRangesParse.failed(this.problem) : ranges = const [];

  final List<PageRange> ranges;
  final PageRangeProblem? problem;

  bool get ok => problem == null;
}

/// Reads ranges such as `1-3,5,8-12`.
///
/// Digits may be Western, Arabic-Indic or Persian; the separator may be the
/// comma or the Arabic comma, and the dash any of the usual dashes. Ranges that
/// are empty, written backwards, repeated, that overlap or that fall outside the
/// document are refused; pages that no range names are simply left out, and
/// the ranges keep the order they were typed in.
abstract final class PageRanges {
  static const int _maxDigits = 7;

  static PageRangesParse parse(String input, {int? pageCount}) {
    final text = asciiDigits(input)
        .replaceAll(RegExp('[‐-―−﹘﹣－]'), '-')
        .replaceAll(RegExp('[،，؛;\n]'), ',');
    if (text.trim().isEmpty) {
      return const PageRangesParse.failed(
        PageRangeProblem(PageRangeProblemKind.empty),
      );
    }
    final ranges = <PageRange>[];
    for (final raw in text.split(',')) {
      final piece = raw.trim();
      if (piece.isEmpty) {
        return const PageRangesParse.failed(
          PageRangeProblem(PageRangeProblemKind.emptyItem),
        );
      }
      final match = RegExp(r'^(\d+)(?:\s*-\s*(\d+))?$').firstMatch(piece);
      if (match == null ||
          match.group(1)!.length > _maxDigits ||
          (match.group(2)?.length ?? 0) > _maxDigits) {
        return PageRangesParse.failed(
          PageRangeProblem(PageRangeProblemKind.invalidItem, text: piece),
        );
      }
      final start = int.parse(match.group(1)!);
      final end = match.group(2) == null ? start : int.parse(match.group(2)!);
      if (start == 0 || end == 0) {
        return PageRangesParse.failed(
          PageRangeProblem(PageRangeProblemKind.zero, text: piece),
        );
      }
      if (start > end) {
        return PageRangesParse.failed(
          PageRangeProblem(PageRangeProblemKind.reversed, text: piece),
        );
      }
      if (pageCount != null && end > pageCount) {
        return PageRangesParse.failed(
          PageRangeProblem(
            PageRangeProblemKind.outOfRange,
            text: piece,
            pageCount: pageCount,
          ),
        );
      }
      ranges.add(PageRange(start, end));
    }
    for (var i = 0; i < ranges.length; i++) {
      for (var j = i + 1; j < ranges.length; j++) {
        if (ranges[i] == ranges[j]) {
          return PageRangesParse.failed(
            PageRangeProblem(
              PageRangeProblemKind.duplicate,
              first: ranges[i],
              second: ranges[j],
            ),
          );
        }
        if (ranges[i].overlaps(ranges[j])) {
          return PageRangesParse.failed(
            PageRangeProblem(
              PageRangeProblemKind.overlap,
              first: ranges[i],
              second: ranges[j],
            ),
          );
        }
      }
    }
    return PageRangesParse.ok(List.unmodifiable(ranges));
  }
}

/// One output of a split: the pages of the source it is made of, in order.
class PagePart {
  const PagePart(this.pages);

  final List<int> pages;
}

/// The two ways to split.
enum SplitMode { ranges, everyPage }

/// What a split will make: the parts, in the order the files are made.
class PagePlan {
  const PagePlan(this.mode, this.parts);

  /// One part per range, in the order typed.
  factory PagePlan.ofRanges(List<PageRange> ranges) => PagePlan(
    SplitMode.ranges,
    List.unmodifiable([for (final r in ranges) PagePart(r.pages)]),
  );

  /// One part per page of a document of [pageCount] pages.
  factory PagePlan.everyPage(int pageCount) => PagePlan(
    SplitMode.everyPage,
    List.unmodifiable([
      for (var n = 1; n <= pageCount; n++) PagePart([n]),
    ]),
  );

  final SplitMode mode;
  final List<PagePart> parts;

  int get length => parts.length;
}

/// The names of the outputs of a split (decision D-44).
///
/// Ranges: `<name>_part_001`, `_part_002`… in the order of the ranges. Every
/// page: `<name>_page_007`, with the number of the page of the original. The
/// numbers are padded with zeros to the width of the largest, at least three
/// digits. A name that is already taken is made unique by the runner, which
/// never replaces a document.
abstract final class SplitNaming {
  static List<String> titles(String base, PagePlan plan) {
    final word = plan.mode == SplitMode.ranges ? 'part' : 'page';
    final largest = plan.mode == SplitMode.ranges
        ? plan.parts.length
        : plan.parts.fold<int>(
            0,
            (m, p) => p.pages.last > m ? p.pages.last : m,
          );
    final width = largest.toString().length < 3 ? 3 : largest.toString().length;
    return [
      for (var i = 0; i < plan.parts.length; i++)
        '${base}_${word}_${(plan.mode == SplitMode.ranges ? i + 1 : plan.parts[i].pages.single).toString().padLeft(width, '0')}',
    ];
  }
}
