/// Platform-agnostic entry point for the ayah share sheet.
///
/// The real implementation renders the ayah as an image and hands it to the
/// OS share sheet, which needs `dart:io`; the web stub explains that sharing
/// is a device feature. Conditional export keeps the web build compiling.
export 'ayah_share_launcher_stub.dart'
    if (dart.library.io) 'ayah_share_launcher_io.dart';
