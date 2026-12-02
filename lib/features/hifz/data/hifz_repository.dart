import 'dart:convert';

import 'package:back_to_prayer/features/hifz/models/hifz_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HifzStorageException implements Exception {
  const HifzStorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'HifzStorageException: $message';
}

/// Local, schema-versioned persistence for the Hifz aggregate state.
class HifzRepository {
  HifzRepository({
    Future<SharedPreferences> Function()? preferencesFactory,
    String? storageKey,
  }) : _preferencesFactory =
           preferencesFactory ?? SharedPreferences.getInstance,
       _storageKey = storageKey ?? defaultStorageKey;

  static const String defaultStorageKey = 'alnoor_hifz_state_v1';

  final Future<SharedPreferences> Function() _preferencesFactory;
  final String _storageKey;
  Future<void> _writeQueue = Future<void>.value();
  HifzStorageException? _unavailableError;

  Future<HifzState> load() => _enqueue(_load);

  Future<void> save(HifzState state) => _enqueue(() => _save(state));

  Future<void> clear() => _enqueue(_clear);

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final unavailableError = _unavailableError;
    if (unavailableError != null) {
      return Future<T>.error(unavailableError);
    }
    final result = _writeQueue.then<T>((_) {
      final queuedUnavailableError = _unavailableError;
      if (queuedUnavailableError != null) throw queuedUnavailableError;
      return operation();
    });
    _writeQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<HifzState> _load() async {
    try {
      final preferences = await _preferencesFactory();
      final raw = preferences.getString(_storageKey);
      if (raw == null) return HifzState();

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Hifz state JSON must be an object.');
      }
      return HifzState.migrate(decoded);
    } on HifzStorageException {
      rethrow;
    } catch (error) {
      throw HifzStorageException('Unable to load Hifz state.', cause: error);
    }
  }

  Future<void> _save(HifzState state) async {
    if (state.schemaVersion != HifzState.currentSchemaVersion) {
      throw HifzStorageException(
        'Unable to save Hifz state: unsupported schema version '
        '${state.schemaVersion}; current version is '
        '${HifzState.currentSchemaVersion}.',
      );
    }
    try {
      final encoded = jsonEncode(state.toJson());
      final preferences = await _preferencesFactory();
      await _mutate(
        preferences,
        () => preferences.setString(_storageKey, encoded),
        failureMessage: 'Unable to save Hifz state.',
        falseResultMessage:
            'Unable to save Hifz state: storage write returned false.',
      );
    } on HifzStorageException {
      rethrow;
    } catch (error) {
      throw HifzStorageException('Unable to save Hifz state.', cause: error);
    }
  }

  Future<void> _clear() async {
    try {
      final preferences = await _preferencesFactory();
      await _mutate(
        preferences,
        () => preferences.remove(_storageKey),
        failureMessage: 'Unable to clear Hifz state.',
        falseResultMessage:
            'Unable to clear Hifz state: storage removal returned false.',
      );
    } on HifzStorageException {
      rethrow;
    } catch (error) {
      throw HifzStorageException('Unable to clear Hifz state.', cause: error);
    }
  }

  Future<void> _mutate(
    SharedPreferences preferences,
    Future<bool> Function() mutation, {
    required String failureMessage,
    required String falseResultMessage,
  }) async {
    final previousRaw = preferences.getString(_storageKey);
    try {
      final succeeded = await mutation();
      if (!succeeded) {
        throw HifzStorageException(falseResultMessage);
      }
    } catch (error) {
      final storageError = error is HifzStorageException
          ? error
          : HifzStorageException(failureMessage, cause: error);
      final recovered = await _restoreCacheAfterFailedMutation(
        preferences,
        previousRaw,
      );
      if (!recovered) {
        _unavailableError = storageError;
      }
      throw storageError;
    }
  }

  /// Legacy SharedPreferences mutates its cache before the platform write
  /// completes. Recovery is verified only when reload restores the exact raw
  /// value that existed before the rejected mutation.
  Future<bool> _restoreCacheAfterFailedMutation(
    SharedPreferences preferences,
    String? previousRaw,
  ) async {
    try {
      await preferences.reload();
      return preferences.getString(_storageKey) == previousRaw;
    } catch (_) {
      return false;
    }
  }
}
