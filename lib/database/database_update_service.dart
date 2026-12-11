export 'src/database_installation.dart';
export 'src/database_update_unsupported.dart'
    if (dart.library.io) 'src/database_update_native.dart'
    if (dart.library.js_interop) 'src/database_update_web.dart';
