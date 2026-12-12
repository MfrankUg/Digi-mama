import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../shared/models/maternal_models.dart';
import '../database/digimama_database.dart';

/// Clean backend integration boundary.
/// Until a verified HTTPS backend is configured, sync remains honestly queued
/// locally and NEVER fakes a "Synced" confirmation.
abstract class SyncBackendClient {
  bool get isConfigured;
  Future<bool> pushMutation(OfflineSyncItem item);
}

class UnconfiguredSyncBackend implements SyncBackendClient {
  const UnconfiguredSyncBackend();

  @override
  bool get isConfigured => false;

  @override
  Future<bool> pushMutation(OfflineSyncItem item) async => false;
}

/// Real HTTPS backend client for hybrid online sync.
///
/// Configure at build/run time:
///   flutter run \
///     --dart-define=DIGIMAMA_API_BASE_URL=https://api.digimama.org \
///     --dart-define=DIGIMAMA_API_TOKEN=your_token
class HttpSyncBackendClient implements SyncBackendClient {
  HttpSyncBackendClient({
    required String baseUrl,
    String apiToken = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _baseUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), ''),
       _apiToken = apiToken.trim(),
       _client = client ?? http.Client();

  factory HttpSyncBackendClient.fromEnvironment({http.Client? client}) {
    return HttpSyncBackendClient(
      baseUrl: const String.fromEnvironment('DIGIMAMA_API_BASE_URL'),
      apiToken: const String.fromEnvironment('DIGIMAMA_API_TOKEN'),
      client: client,
    );
  }

  final String _baseUrl;
  final String _apiToken;
  final http.Client _client;
  final Duration timeout;

  @override
  bool get isConfigured => _baseUrl.isNotEmpty;

  @override
  Future<bool> pushMutation(OfflineSyncItem item) async {
    if (!isConfigured) return false;
    final uri = Uri.tryParse('$_baseUrl/v1/sync/mutations');
    if (uri == null || !uri.hasScheme) return false;

    try {
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (_apiToken.isNotEmpty) 'Authorization': 'Bearer $_apiToken',
            },
            body: jsonEncode({
              'id': item.id,
              'entity_type': item.entityType,
              'entity_id': item.entityId,
              'action': item.action,
              'payload': jsonDecode(item.payloadJson),
              'created_at': item.createdAt.toIso8601String(),
            }),
          )
          .timeout(timeout);
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('HttpSyncBackendClient push failed: $e');
      return false;
    }
  }
}

class SyncRunResult {
  const SyncRunResult({
    required this.attempted,
    required this.synced,
    required this.failed,
    required this.message,
  });

  final int attempted;
  final int synced;
  final int failed;
  final String message;
}

class OfflineSyncService {
  OfflineSyncService({
    required this.database,
    SyncBackendClient? backendClient,
  }) : _backend =
           backendClient ??
           (() {
             final env = HttpSyncBackendClient.fromEnvironment();
             return env.isConfigured ? env : const UnconfiguredSyncBackend();
           })();

  final DigiMamaDatabase database;
  final SyncBackendClient _backend;
  static const _uuid = Uuid();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _syncInFlight = false;

  bool get isCloudConfigured => _backend.isConfigured;

  /// Listens for network reconnection and automatically pushes queued items
  /// whenever a cloud backend is configured.
  void startAutoSync() {
    if (_connectivitySub != null || !_backend.isConfigured) return;
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (online && !_syncInFlight) {
          unawaited(attemptSync());
        }
      });
    } catch (_) {
      // Ignore in widget tests / unsupported environments.
    }
  }

  void dispose() {
    _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  Future<void> enqueueMutation({
    required String entityType,
    required String entityId,
    required String action,
    required Map<String, Object?> payload,
  }) async {
    final item = OfflineSyncItem(
      id: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      action: action,
      payloadJson: jsonEncode(payload),
      status: 'pending',
      retryCount: 0,
      createdAt: DateTime.now(),
    );
    await database.enqueueSync(item);
  }

  Future<SyncRunResult> attemptSync() async {
    final queue = await database.getSyncQueue();
    final pending = queue.where((e) => e.status != 'synced').toList();

    if (pending.isEmpty) {
      return const SyncRunResult(
        attempted: 0,
        synced: 0,
        failed: 0,
        message: 'All local records are safely stored on this device.',
      );
    }

    if (!_backend.isConfigured) {
      return SyncRunResult(
        attempted: 0,
        synced: 0,
        failed: 0,
        message:
            '${pending.length} record(s) saved locally. Cloud sync is not configured yet — your data stays safe offline.',
      );
    }

    List<ConnectivityResult> connectivity;
    try {
      connectivity = await Connectivity().checkConnectivity();
    } catch (_) {
      connectivity = [ConnectivityResult.none];
    }

    if (connectivity.every((c) => c == ConnectivityResult.none)) {
      return SyncRunResult(
        attempted: 0,
        synced: 0,
        failed: 0,
        message:
            'No internet connection. ${pending.length} record(s) remain queued safely offline.',
      );
    }

    if (_syncInFlight) {
      return const SyncRunResult(
        attempted: 0,
        synced: 0,
        failed: 0,
        message: 'Sync is already in progress.',
      );
    }

    _syncInFlight = true;
    var synced = 0;
    var failed = 0;
    try {
      for (final item in pending) {
        final ok = await _backend.pushMutation(item);
        if (ok) {
          await database.updateSyncStatus(item.id, 'synced', item.retryCount);
          synced++;
        } else {
          await database.updateSyncStatus(
            item.id,
            'failed',
            item.retryCount + 1,
          );
          failed++;
        }
      }
    } finally {
      _syncInFlight = false;
    }

    return SyncRunResult(
      attempted: pending.length,
      synced: synced,
      failed: failed,
      message: failed == 0
          ? 'Synced $synced record(s) with DigiMama Care Server.'
          : 'Synced $synced, $failed pending retry.',
    );
  }
}
