/// Who wrote a line of the conversation.
enum AssistantRole { user, assistant }

/// One line of the conversation. A question that could not be answered stays in
/// the list, marked [failed], so the person can send it again.
class AssistantMessage {
  const AssistantMessage({
    required this.role,
    required this.text,
    this.failed = false,
  });

  final AssistantRole role;
  final String text;
  final bool failed;

  AssistantMessage copyWith({bool? failed}) =>
      AssistantMessage(role: role, text: text, failed: failed ?? this.failed);
}

/// The text of a document, ready to be sent: the pages in order, each one
/// marked `[Page n]`.
class DocumentText {
  const DocumentText({
    required this.text,
    required this.pages,
    required this.truncated,
    required this.fromOcr,
  });

  final String text;

  /// How many pages the text covers.
  final int pages;

  /// Whether the document is longer than what was read (too many pages or too
  /// much text), so the answers cover the first part only.
  final bool truncated;

  /// Whether the text was read from pictures (OCR) and not taken from the file.
  final bool fromOcr;
}

/// What the service reports about itself.
class AssistantServerStatus {
  const AssistantServerStatus({
    required this.configured,
    this.protected = false,
  });

  /// Whether the service has a Gemini key.
  final bool configured;

  /// Whether the service asks for an access code.
  final bool protected;
}

/// Why a step of the assistant failed. Each has its own text for the person.
enum AssistantProblem {
  // The document.
  passwordProtected,
  unreadable,
  noText,
  readingFailed,
  // The service.
  badAddress,
  noConnection,
  unauthorized,
  timeout,
  notConfigured,
  busy,
  tooLarge,
  blocked,
  emptyAnswer,
  server,
}

/// A failure of the service or of the link to it. It never carries a document
/// or a key.
class AssistantException implements Exception {
  const AssistantException(this.problem, [this.detail = '']);

  final AssistantProblem problem;

  /// For the log, not the person.
  final String detail;

  @override
  String toString() => 'AssistantException(${problem.name}): $detail';
}

/// A document whose text could not be had.
class DocumentTextException implements Exception {
  const DocumentTextException(this.problem);

  /// One of the document problems of [AssistantProblem].
  final AssistantProblem problem;

  @override
  String toString() => 'DocumentTextException(${problem.name})';
}

/// The person stopped reading the document.
class DocumentTextCancelled implements Exception {
  const DocumentTextCancelled();
}
