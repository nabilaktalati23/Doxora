import 'package:document_app/features/documents/domain/document.dart';

/// How the bytes of a format are laid out, which decides how a file is
/// recognised and checked.
enum ImportContainer {
  /// A PDF file: `%PDF-` near the start.
  pdf,

  /// A single picture with its own signature.
  jpeg,
  png,
  webp,

  /// A ZIP archive: Office Open XML (docx, xlsx, pptx) and OpenDocument (odt,
  /// ods, odp) files. The archive's own list of parts says what it holds.
  zip,

  /// An OLE2 compound file: the old binary Office formats (doc, xls, ppt).
  ole2,

  /// Rich Text Format: starts with `{\rtf`.
  rtf,

  /// Plain text in any encoding: txt, md, csv.
  text,
}

/// A file type that can be imported, with how to recognise it by its name, by
/// the type the system reports, and by its bytes.
///
/// This is the one list of supported formats: the importer, the picker's
/// filter and the stored record all read it, so adding a format means adding a
/// value here and nothing else in the pipeline. A format only says what the
/// bytes are and how to check them; it says nothing about showing or editing
/// them, which no format can do yet. Import keeps the original bytes untouched.
enum ImportFormat {
  pdf(
    kind: DocumentKind.pdf,
    container: ImportContainer.pdf,
    extensions: ['pdf'],
    mimeType: 'application/pdf',
    mimeAliases: ['application/x-pdf'],
  ),
  jpeg(
    kind: DocumentKind.image,
    container: ImportContainer.jpeg,
    extensions: ['jpg', 'jpeg'],
    mimeType: 'image/jpeg',
    mimeAliases: ['image/jpg', 'image/pjpeg'],
  ),
  png(
    kind: DocumentKind.image,
    container: ImportContainer.png,
    extensions: ['png'],
    mimeType: 'image/png',
  ),
  webp(
    kind: DocumentKind.image,
    container: ImportContainer.webp,
    extensions: ['webp'],
    mimeType: 'image/webp',
  ),

  // Word processors.
  doc(
    kind: DocumentKind.word,
    container: ImportContainer.ole2,
    extensions: ['doc'],
    mimeType: 'application/msword',
    mimeAliases: ['application/x-msword', 'application/vnd.ms-word'],
    oleStreams: ['WordDocument'],
  ),
  docx(
    kind: DocumentKind.word,
    container: ImportContainer.zip,
    extensions: ['docx'],
    mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    mimeAliases: _zipTypes,
    zipParts: ['[Content_Types].xml', 'word/document.xml'],
    mayBeEncrypted: true,
  ),
  odt(
    kind: DocumentKind.word,
    container: ImportContainer.zip,
    extensions: ['odt'],
    mimeType: 'application/vnd.oasis.opendocument.text',
    mimeAliases: _zipTypes,
    odfMimeType: 'application/vnd.oasis.opendocument.text',
  ),
  rtf(
    kind: DocumentKind.word,
    container: ImportContainer.rtf,
    extensions: ['rtf'],
    mimeType: 'application/rtf',
    mimeAliases: ['text/rtf', 'application/x-rtf', 'text/richtext'],
  ),

  // Spreadsheets.
  xls(
    kind: DocumentKind.spreadsheet,
    container: ImportContainer.ole2,
    extensions: ['xls'],
    mimeType: 'application/vnd.ms-excel',
    mimeAliases: ['application/x-msexcel', 'application/excel'],
    oleStreams: ['Workbook', 'Book'],
  ),
  xlsx(
    kind: DocumentKind.spreadsheet,
    container: ImportContainer.zip,
    extensions: ['xlsx'],
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    mimeAliases: _zipTypes,
    zipParts: ['[Content_Types].xml', 'xl/workbook.xml'],
    mayBeEncrypted: true,
  ),
  csv(
    kind: DocumentKind.spreadsheet,
    container: ImportContainer.text,
    extensions: ['csv'],
    mimeType: 'text/csv',
    // Windows reports a CSV file as an Excel one, and some providers as text.
    mimeAliases: [
      'text/comma-separated-values',
      'application/csv',
      'text/x-csv',
      'application/x-csv',
      'application/vnd.ms-excel',
      'text/plain',
    ],
  ),
  ods(
    kind: DocumentKind.spreadsheet,
    container: ImportContainer.zip,
    extensions: ['ods'],
    mimeType: 'application/vnd.oasis.opendocument.spreadsheet',
    mimeAliases: _zipTypes,
    odfMimeType: 'application/vnd.oasis.opendocument.spreadsheet',
  ),

  // Presentations.
  ppt(
    kind: DocumentKind.presentation,
    container: ImportContainer.ole2,
    extensions: ['ppt'],
    mimeType: 'application/vnd.ms-powerpoint',
    mimeAliases: ['application/mspowerpoint', 'application/powerpoint'],
    oleStreams: ['PowerPoint Document'],
  ),
  pptx(
    kind: DocumentKind.presentation,
    container: ImportContainer.zip,
    extensions: ['pptx'],
    mimeType: 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    mimeAliases: _zipTypes,
    zipParts: ['[Content_Types].xml', 'ppt/presentation.xml'],
    mayBeEncrypted: true,
  ),
  odp(
    kind: DocumentKind.presentation,
    container: ImportContainer.zip,
    extensions: ['odp'],
    mimeType: 'application/vnd.oasis.opendocument.presentation',
    mimeAliases: _zipTypes,
    odfMimeType: 'application/vnd.oasis.opendocument.presentation',
  ),

  // Plain text.
  txt(
    kind: DocumentKind.text,
    container: ImportContainer.text,
    extensions: ['txt'],
    mimeType: 'text/plain',
  ),
  md(
    kind: DocumentKind.text,
    container: ImportContainer.text,
    extensions: ['md'],
    mimeType: 'text/markdown',
    mimeAliases: ['text/x-markdown', 'text/plain'],
  );

  const ImportFormat({
    required this.kind,
    required this.container,
    required this.extensions,
    required this.mimeType,
    this.mimeAliases = const [],
    this.zipParts = const [],
    this.odfMimeType,
    this.oleStreams = const [],
    this.mayBeEncrypted = false,
  });

  /// What a ZIP-based document is sometimes reported as.
  static const List<String> _zipTypes = [
    'application/zip',
    'application/x-zip-compressed',
  ];

  /// The category of the document, which is what the library groups and
  /// filters by.
  final DocumentKind kind;

  final ImportContainer container;

  /// Lower case, without the dot. The first is the one stored.
  final List<String> extensions;

  /// The type stored with the document.
  final String mimeType;

  final List<String> mimeAliases;

  /// For a ZIP-based Office Open XML format: parts the archive must hold.
  final List<String> zipParts;

  /// For an OpenDocument format: what its `mimetype` entry must say.
  final String? odfMimeType;

  /// For an OLE2 format: names of streams, one of which must be in the file.
  final List<String> oleStreams;

  /// Whether a password-protected file of this format, which is an OLE2 file
  /// and not a ZIP, is accepted. It is stored like any other and not opened.
  final bool mayBeEncrypted;

  /// The extension used for the file in the private storage.
  String get storedExtension => extensions.first;

  /// Every extension the importer accepts, for the picker's filter.
  static List<String> get allExtensions => [
    for (final format in values) ...format.extensions,
  ];

  /// The format for a file name, by its extension, or null.
  static ImportFormat? forName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return null;
    final extension = name.substring(dot + 1).toLowerCase();
    for (final format in values) {
      if (format.extensions.contains(extension)) return format;
    }
    return null;
  }

  /// Whether the type a system reports can be this format. A missing type, or
  /// one that says nothing (`application/octet-stream`), agrees with anything;
  /// any other type must be this format's.
  bool acceptsMimeType(String? reported) {
    if (reported == null) return true;
    final type = reported.split(';').first.trim().toLowerCase();
    if (type.isEmpty ||
        type == 'application/octet-stream' ||
        type == 'binary/octet-stream' ||
        type == '*/*') {
      return true;
    }
    return type == mimeType || mimeAliases.contains(type);
  }

  /// Whether [head] (the first bytes of a file) starts like this format. For a
  /// ZIP or OLE2 format this only says the container is right; the check of
  /// what is inside is made on the stored copy (`validateStoredFile`).
  bool matchesHead(List<int> head) => switch (container) {
    // A PDF may have a few bytes before its header; the specification allows
    // the first 1,024.
    ImportContainer.pdf => _find(head, _pdfMagic, within: 1024) >= 0,
    ImportContainer.jpeg => _startsWith(head, const [0xFF, 0xD8, 0xFF]),
    ImportContainer.png => _startsWith(head, _pngMagic),
    ImportContainer.webp =>
      head.length >= 12 &&
          _startsWith(head, const [0x52, 0x49, 0x46, 0x46]) &&
          _startsWith(head.sublist(8), const [0x57, 0x45, 0x42, 0x50]),
    ImportContainer.zip =>
      _startsWith(head, _zipMagic) ||
          (mayBeEncrypted && _startsWith(head, _ole2Magic)),
    ImportContainer.ole2 => _startsWith(head, _ole2Magic),
    ImportContainer.rtf => _startsWith(head, const [
      0x7B,
      0x5C,
      0x72,
      0x74,
      0x66,
    ]),
    ImportContainer.text => looksLikeText(head),
  };

  /// How many bytes at the start of a file are needed to tell its format.
  static const int headLength = 1024;

  static const List<int> _pdfMagic = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
  static const List<int> _pngMagic = [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  static const List<int> _zipMagic = [0x50, 0x4B, 0x03, 0x04]; // PK..
  static const List<int> _ole2Magic = [
    0xD0,
    0xCF,
    0x11,
    0xE0,
    0xA1,
    0xB1,
    0x1A,
    0xE1,
  ];

  /// Whether [head] is the start of a text file: in any encoding, but not
  /// bytes that are plainly something else.
  ///
  /// A byte-order mark says it is text. Otherwise a file with a NUL byte, with
  /// more than 2% control characters, or that starts with the signature of a
  /// PDF, an image, a ZIP or an OLE2 file, is not text.
  static bool looksLikeText(List<int> head) {
    if (head.isEmpty) return false;
    if (_startsWith(head, const [0xEF, 0xBB, 0xBF]) ||
        _startsWith(head, const [0xFF, 0xFE]) ||
        _startsWith(head, const [0xFE, 0xFF])) {
      return true;
    }
    for (final signature in [
      _pngMagic,
      _zipMagic,
      _ole2Magic,
      const [0xFF, 0xD8, 0xFF],
      const [0x25, 0x50, 0x44, 0x46, 0x2D],
    ]) {
      if (_startsWith(head, signature)) return false;
    }
    var control = 0;
    for (final byte in head) {
      if (byte == 0) return false;
      if ((byte < 0x20 &&
              byte != 0x09 &&
              byte != 0x0A &&
              byte != 0x0D &&
              byte != 0x0C) ||
          byte == 0x7F) {
        control++;
      }
    }
    return control * 50 <= head.length;
  }

  static bool _startsWith(List<int> bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  static int _find(List<int> bytes, List<int> pattern, {required int within}) {
    final last =
        (bytes.length < within ? bytes.length : within) - pattern.length;
    for (var start = 0; start <= last; start++) {
      var match = true;
      for (var i = 0; i < pattern.length; i++) {
        if (bytes[start + i] != pattern[i]) {
          match = false;
          break;
        }
      }
      if (match) return start;
    }
    return -1;
  }
}
