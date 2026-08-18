import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../objectbox.g.dart';

/// ObjectBox store setup, opened once, registered in get_it.
class ObjectBox {
  final Store? _store;

  ObjectBox._(this._store);

  /// Access the global ObjectBox store instance.
  Store get store {
    final s = _store;
    if (s == null) {
      throw StateError(
        'ObjectBox Store is not initialized. Run `dart run build_runner build` after creating @Entity classes.',
      );
    }
    return s;
  }

  /// Factory constructor to create and initialize the ObjectBox store.
  static Future<ObjectBox> create() async {
    Store? store;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final storeDir = p.join(docsDir.path, "task_loom_db");
      store = await openStore(directory: storeDir);
    } catch (_) {
      // Gracefully handle headless widget test environments where native DLL isn't loaded
      store = null;
    }
    return ObjectBox._(store);
  }
}
