import 'package:hydrated_bloc/hydrated_bloc.dart';

class InMemoryStorage implements Storage {
  final Map<String, dynamic> _store = {};

  @override
  dynamic read(String key) => _store[key];

  @override
  Future<void> write(String key, dynamic value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }

  @override
  Future<void> close() async {}
}

InMemoryStorage installHydratedStorageStub([Map<String, dynamic>? seed]) {
  final storage = InMemoryStorage();
  if (seed != null) {
    seed.forEach(storage.write);
  }
  HydratedBloc.storage = storage;
  return storage;
}
