/// Acquisition origin of a local image supplied for scene analysis.
enum ImageSourceType { camera, gallery }

/// Shared UI/plugin-independent image input contract for backend analysis.
class ImageInput {
  const ImageInput({
    required this.filePath,
    required this.fileName,
    required this.source,
    this.mimeType,
    this.sizeBytes,
    this.width,
    this.height,
  });

  final String filePath;
  final String fileName;
  final String? mimeType;
  final int? sizeBytes;
  final int? width;
  final int? height;
  final ImageSourceType source;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ImageInput &&
            runtimeType == other.runtimeType &&
            filePath == other.filePath &&
            fileName == other.fileName &&
            mimeType == other.mimeType &&
            sizeBytes == other.sizeBytes &&
            width == other.width &&
            height == other.height &&
            source == other.source;
  }

  @override
  int get hashCode => Object.hash(
    filePath,
    fileName,
    mimeType,
    sizeBytes,
    width,
    height,
    source,
  );

  @override
  String toString() {
    return 'ImageInput(fileName: $fileName, source: ${source.name}, '
        'mimeType: $mimeType, sizeBytes: $sizeBytes, width: $width, height: $height)';
  }
}
