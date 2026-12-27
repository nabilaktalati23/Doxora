import 'package:document_app/features/documents/domain/document.dart';

/// Sends documents to another app (the share sheet of the system).
abstract interface class DocumentSharer {
  /// Offers [documents] to the person's choice of apps, each as a file named
  /// after its title. Completes when the share sheet has taken them; throws
  /// [DocumentShareException] if a document cannot be shared.
  Future<void> share(List<Document> documents);
}

/// A document could not be shared; [reason] is for the log, not the person.
class DocumentShareException implements Exception {
  const DocumentShareException(this.reason);

  final String reason;

  @override
  String toString() => 'DocumentShareException: $reason';
}
