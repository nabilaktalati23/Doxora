/// What the phone has at this moment, read before a heavy tool starts.
class ResourceSnapshot {
  const ResourceSnapshot({
    required this.freeBytes,
    required this.availableMemoryBytes,
    required this.memoryThresholdBytes,
    required this.lowMemory,
  });

  /// Free space of the volume the library is on (Android `StatFs`).
  final int freeBytes;

  /// Memory the system has available (`ActivityManager.MemoryInfo.availMem`).
  final int availableMemoryBytes;

  /// The level below which the system counts memory as low
  /// (`ActivityManager.MemoryInfo.threshold`).
  final int memoryThresholdBytes;

  /// Whether the system already says memory is low.
  final bool lowMemory;

  /// The memory a tool can use before the system starts to kill apps.
  int get memoryHeadroomBytes => lowMemory
      ? 0
      : (availableMemoryBytes - memoryThresholdBytes).clamp(0, 1 << 62);
}

/// Reads the free space and the available memory. The real one asks Android
/// through a method channel; tests use a fake.
abstract interface class DeviceResources {
  /// The snapshot for the volume that holds [path]. Throws if it cannot be read.
  Future<ResourceSnapshot> read(String path);
}
