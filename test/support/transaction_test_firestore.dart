import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

// A local test double serializes commits and applies buffered writes atomically.
// Firestore permissions and retry semantics require a Firebase integration test.
class TransactionTestFirestore implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> documents = {
    'clients/cliente': {'name': 'Cliente'},
    'vehicles/carro': {'clientId': 'cliente'},
    'vehicles/outro': {'clientId': 'outro-cliente'},
  };
  Future<void> _last = Future<void>.value();
  int _nextId = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(this, path);

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final previous = _last;
    final done = Completer<void>();
    _last = done.future;
    await previous;
    try {
      final transaction = _Transaction(documents);
      final result = await transactionHandler(transaction);
      for (final write in transaction.writes) {
        write();
      }
      return result;
    } finally {
      done.complete();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.database, this.path);

  final TransactionTestFirestore database;
  @override
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Reference(this.path, path ?? 'doc-${database._nextId++}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Reference implements DocumentReference<Map<String, dynamic>> {
  _Reference(this.collectionPath, this.id);

  final String collectionPath;
  @override
  final String id;

  @override
  String get path => '$collectionPath/$id';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Snapshot<T extends Object?> implements DocumentSnapshot<T> {
  _Snapshot(this.id, this._data);

  @override
  final String id;
  final T? _data;

  @override
  bool get exists => _data != null;

  @override
  T? data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transaction implements Transaction {
  _Transaction(this.documents);

  final Map<String, Map<String, dynamic>> documents;
  final writes = <void Function()>[];

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> ref,
  ) async {
    if (writes.isNotEmpty) throw StateError('Read after write');
    return _Snapshot<T>(ref.id, documents[ref.path] as T?);
  }

  @override
  Transaction set<T>(DocumentReference<T> ref, T data, [SetOptions? options]) {
    writes.add(
      () => documents[ref.path] = _resolveTimestamps(
        data as Map<String, dynamic>,
      ),
    );
    return this;
  }

  @override
  Transaction update(DocumentReference ref, Map<Object, Object?> data) {
    writes.add(() => documents[ref.path]!.addAll(_resolveTimestamps(data)));
    return this;
  }

  Map<String, dynamic> _resolveTimestamps(Map<Object, Object?> data) => {
    for (final entry in data.entries)
      entry.key as String: entry.value is FieldValue
          ? Timestamp(1, 0)
          : entry.value,
  };

  @override
  Transaction delete(DocumentReference ref) {
    writes.add(() => documents.remove(ref.path));
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
