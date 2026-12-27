import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:flutter/services.dart';

/// The free space and memory of the phone, from Android: `StatFs` for the space
/// of the volume that holds a path and `ActivityManager.MemoryInfo` for the
/// memory. `MainActivity.kt` answers the channel.
class ChannelDeviceResources implements DeviceResources {
  const ChannelDeviceResources();

  static const MethodChannel _channel = MethodChannel(
    'com.doxora.app/resources',
  );

  @override
  Future<ResourceSnapshot> read(String path) async {
    final reply = await _channel.invokeMapMethod<String, Object?>('snapshot', {
      'path': path,
    });
    if (reply == null) throw StateError('no reply for the resources');
    return ResourceSnapshot(
      freeBytes: (reply['freeBytes']! as num).toInt(),
      availableMemoryBytes: (reply['availMem']! as num).toInt(),
      memoryThresholdBytes: (reply['threshold']! as num).toInt(),
      lowMemory: reply['lowMemory']! as bool,
    );
  }
}
