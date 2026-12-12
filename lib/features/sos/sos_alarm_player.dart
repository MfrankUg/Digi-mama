import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pure-Dart offline emergency alarm synthesizer and haptic alert driver.
///
/// Generates a loud, unmistakable dual-tone emergency siren WAV in memory
/// (no external audio files or network required) and plays it in a loop when
/// SOS is activated, alongside rhythmic heavy haptic pulses.
class SosAlarmPlayer {
  AudioPlayer? _sirenPlayer;
  AudioPlayer? _beepPlayer;
  Timer? _hapticTimer;
  Uint8List? _sirenWav;
  Uint8List? _beepWav;
  bool _playing = false;
  bool _muted = false;

  bool get isPlaying => _playing;
  bool get isMuted => _muted;

  /// Plays a crisp short countdown tick tone + light haptic.
  Future<void> playCountdownBeep() async {
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
    if (_muted) return;
    try {
      _beepWav ??= _buildToneWav(
        durationMs: 140,
        freqStartHz: 960,
        freqEndHz: 960,
        volume: 0.75,
      );
      _beepPlayer ??= AudioPlayer();
      await _beepPlayer!.setReleaseMode(ReleaseMode.stop);
      await _beepPlayer!.setVolume(1.0);
      await _beepPlayer!.play(BytesSource(_beepWav!));
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  /// Starts the continuous pulsing emergency siren + rhythmic haptic alerts.
  Future<void> startAlarm() async {
    if (_playing) return;
    _playing = true;
    _startHaptics();
    if (!_muted) {
      await _playSirenLoop();
    }
  }

  /// Mutes or unmutes the audible siren while keeping SOS active.
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (!_playing) return;
    if (muted) {
      await _stopAudioOnly();
    } else {
      await _playSirenLoop();
    }
  }

  /// Immediately silences the siren and stops haptic alerts.
  Future<void> stopAlarm() async {
    _playing = false;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    await _stopAudioOnly();
  }

  Future<void> _playSirenLoop() async {
    try {
      _sirenWav ??= _buildEmergencySirenWav();
      _sirenPlayer ??= AudioPlayer();
      await _sirenPlayer!.setReleaseMode(ReleaseMode.loop);
      await _sirenPlayer!.setVolume(1.0);
      await _sirenPlayer!.play(BytesSource(_sirenWav!));
    } catch (e) {
      debugPrint('SosAlarmPlayer audio fallback: $e');
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  Future<void> _stopAudioOnly() async {
    try {
      await _sirenPlayer?.stop();
    } catch (_) {}
    try {
      await _beepPlayer?.stop();
    } catch (_) {}
  }

  void _startHaptics() {
    _hapticTimer?.cancel();
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
    _hapticTimer = Timer.periodic(const Duration(milliseconds: 650), (_) {
      if (!_playing) return;
      try {
        HapticFeedback.heavyImpact();
      } catch (_) {}
    });
  }

  Future<void> dispose() async {
    await stopAlarm();
    try {
      await _sirenPlayer?.dispose();
    } catch (_) {}
    try {
      await _beepPlayer?.dispose();
    } catch (_) {}
    _sirenPlayer = null;
    _beepPlayer = null;
  }

  /// Generates a 1.2s two-pulse sweeping emergency siren (880Hz -> 1320Hz -> 880Hz)
  /// as a 16-bit mono PCM WAV buffer.
  static Uint8List _buildEmergencySirenWav() {
    const sampleRate = 22050;
    const durationSec = 1.2;
    final sampleCount = (sampleRate * durationSec).round();
    final pcm = Int16List(sampleCount);

    double phase = 0;
    for (var i = 0; i < sampleCount; i++) {
      final t = i / sampleRate;
      // Two urgent sweeps per 1.2s cycle with a brief crisp gap
      final cyclePos = (t % 0.6) / 0.6;
      final isGap = cyclePos > 0.88;
      if (isGap) {
        pcm[i] = 0;
        continue;
      }
      final sweep = math.sin(cyclePos * math.pi);
      final freq = 860.0 + 480.0 * sweep;
      phase += 2 * math.pi * freq / sampleRate;
      // Add slight 2nd harmonic for strong phone-speaker audibility
      final wave = 0.78 * math.sin(phase) + 0.22 * math.sin(phase * 2);
      // Smooth 10ms fade at edges of each pulse
      double env = 1.0;
      if (cyclePos < 0.04) env = cyclePos / 0.04;
      if (cyclePos > 0.82) env = ((0.88 - cyclePos) / 0.06).clamp(0.0, 1.0);
      pcm[i] = (wave * env * 29000).round().clamp(-32767, 32767);
    }

    return _encodeWav(pcm, sampleRate);
  }

  static Uint8List _buildToneWav({
    required int durationMs,
    required double freqStartHz,
    required double freqEndHz,
    required double volume,
  }) {
    const sampleRate = 22050;
    final sampleCount = (sampleRate * durationMs / 1000).round();
    final pcm = Int16List(sampleCount);
    double phase = 0;
    for (var i = 0; i < sampleCount; i++) {
      final frac = i / sampleCount;
      final freq = freqStartHz + (freqEndHz - freqStartHz) * frac;
      phase += 2 * math.pi * freq / sampleRate;
      double env = 1.0;
      if (frac < 0.08) env = frac / 0.08;
      if (frac > 0.82) env = ((1.0 - frac) / 0.18).clamp(0.0, 1.0);
      pcm[i] = (math.sin(phase) * env * volume * 30000).round().clamp(
        -32767,
        32767,
      );
    }
    return _encodeWav(pcm, sampleRate);
  }

  static Uint8List _encodeWav(Int16List samples, int sampleRate) {
    final dataSize = samples.length * 2;
    final bytes = ByteData(44 + dataSize);
    // RIFF header
    bytes.setUint32(0, 0x52494646, Endian.big); // "RIFF"
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    bytes.setUint32(8, 0x57415645, Endian.big); // "WAVE"
    // fmt chunk
    bytes.setUint32(12, 0x666d7420, Endian.big); // "fmt "
    bytes.setUint32(16, 16, Endian.little); // PCM chunk size
    bytes.setUint16(20, 1, Endian.little); // AudioFormat = PCM
    bytes.setUint16(22, 1, Endian.little); // NumChannels = 1
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    bytes.setUint16(32, 2, Endian.little); // BlockAlign
    bytes.setUint16(34, 16, Endian.little); // BitsPerSample
    // data chunk
    bytes.setUint32(36, 0x64617461, Endian.big); // "data"
    bytes.setUint32(40, dataSize, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      bytes.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
