import 'legacy_file_loader_stub.dart'
    if (dart.library.io) 'legacy_file_loader_io.dart' as impl;

Future<String?> loadLegacyProjectsJsonRaw() => impl.loadLegacyProjectsJsonRaw();