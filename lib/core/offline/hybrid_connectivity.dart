import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Tracks whether the device currently has network connectivity so DigiMama
/// can seamlessly switch between offline-first and online hybrid capabilities.
class HybridConnectivityMonitor {
  HybridConnectivityMonitor({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Checks current online status safely (never throws in tests or web).
  Future<bool> checkIsOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } catch (_) {
      return false;
    }
  }

  /// Emits the initial connectivity state followed by live updates.
  Stream<bool> watchIsOnline() async* {
    yield await checkIsOnline();
    try {
      await for (final results in _connectivity.onConnectivityChanged) {
        yield _hasConnection(results);
      }
    } catch (_) {
      // Keep the last emitted value if platform streams aren't available.
    }
  }
}
