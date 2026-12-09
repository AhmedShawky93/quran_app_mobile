/// Adhan notifications are platform dependent: real scheduling on Android and
/// iOS, a no-op everywhere else (web has no local notification scheduling).
export 'adhan_scheduler_stub.dart'
    if (dart.library.io) 'adhan_scheduler_io.dart';
