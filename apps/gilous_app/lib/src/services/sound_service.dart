import 'package:audioplayers/audioplayers.dart';

enum GilousSound {
  tile,
  valid,
  penalty,
  victory,
}

class SoundService {
  SoundService([this._player]);

  AudioPlayer? _player;

  Future<void> play(GilousSound sound, {required bool enabled}) async {
    if (!enabled) return;
    final assetPath = switch (sound) {
      GilousSound.tile => 'sounds/tile.wav',
      GilousSound.valid => 'sounds/valid.wav',
      GilousSound.penalty => 'sounds/penalty.wav',
      GilousSound.victory => 'sounds/victory.wav',
    };
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(AssetSource(assetPath));
    } catch (_) {
      // Ignore les environnements sans plugin audio (ex: tests widget headless).
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
