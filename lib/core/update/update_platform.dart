// Picks the platform implementation: dart:io builds get a real installer,
// the web build just reloads (it is always served at the latest version).
export 'update_platform_stub.dart'
    if (dart.library.io) 'update_platform_io.dart'
    if (dart.library.js_interop) 'update_platform_web.dart';
