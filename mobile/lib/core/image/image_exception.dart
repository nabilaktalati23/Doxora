/// Why an image could not be processed.
enum ImageErrorCode {
  /// The file is missing or cannot be read.
  unreadable,

  /// The bytes are not a picture this engine can decode.
  unsupportedImage,

  /// The corners are not a page: crossed, tiny or far outside the picture.
  invalidCorners,

  /// A number outside what the operation accepts (a size, a quality).
  invalidParameter,

  /// The result could not be written.
  outputFailed,
}

/// A failure of the image engine that the caller can show or recover from.
///
/// Programming mistakes (a frame whose byte count does not match its size, a
/// quarter turn of 7) are [ArgumentError]s instead: they are bugs, not
/// conditions of the picture.
class ImageProcessingException implements Exception {
  const ImageProcessingException(this.code, this.message);

  final ImageErrorCode code;
  final String message;

  @override
  String toString() => 'ImageProcessingException(${code.name}): $message';
}
