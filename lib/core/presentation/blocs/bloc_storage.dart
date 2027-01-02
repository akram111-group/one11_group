import 'package:flutter/foundation.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

Future<void> initializeBlocStorage() async {
  try {
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: kIsWeb
          ? HydratedStorageDirectory.web
          : HydratedStorageDirectory(
              (await getApplicationCacheDirectory()).path,
            ),
    );
  } on Exception {
    // A missing cache must not block sign-in or access to the rest of the app.
    HydratedBloc.storage = MemoryBlocStorage();
  }
}

class MemoryBlocStorage implements Storage {
  final _values = <String, dynamic>{};
  @override
  dynamic read(String key) => _values[key];
  @override
  Future<void> write(String key, dynamic value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> clear() async => _values.clear();
  @override
  Future<void> close() => clear();
}

Storage catalogueStorage() {
  try {
    return HydratedBloc.storage;
  } on StorageNotFound {
    // Standalone previews can run without the application storage bootstrap.
    return MemoryBlocStorage();
  }
}
