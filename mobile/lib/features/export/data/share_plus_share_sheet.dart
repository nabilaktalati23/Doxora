import 'package:document_app/features/export/domain/export_models.dart';
import 'package:share_plus/share_plus.dart';

/// The system share sheet (`share_plus`), the same one Files uses.
class SharePlusShareSheet implements ShareSheet {
  const SharePlusShareSheet();

  @override
  Future<void> shareFiles(List<ShareFile> files) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          for (final f in files)
            XFile(f.path, mimeType: f.mimeType, name: f.name),
        ],
      ),
    );
  }
}
