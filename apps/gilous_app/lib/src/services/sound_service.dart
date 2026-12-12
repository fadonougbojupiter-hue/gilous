import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:gilous_engine/gilous_engine.dart';

/// Piste musicale du chrono 180 s selon l'instantané (Phase 16) :
/// recherche = musique principale, départage = musique de départage, sinon aucune.
/// La piste n'est jamais demandée avant la phase de recherche (pas d'aide sonore prématurée).
String? musicTrackForSnapshot(MatchSnapshot? snap) {
  if (snap == null) return null;
  if (snap.status == MatchStatus.tiebreak && snap.tiebreak != null) {
    return 'tiebreak';
  }
  if (snap.status == MatchStatus.playing &&
      snap.currentRound?.phase == RoundPhase.searching) {
    return 'main';
  }
  return null;
}

/// Arrête ou (re)lance la musique selon la piste désirée et les réglages.
Future<void> syncMusicForSnapshot(
  SoundService service,
  MatchSnapshot? snap, {
  required bool musicEnabled,
  required double musicVolume,
}) async {
  final track = musicTrackForSnapshot(snap);
  if (track == null || !musicEnabled) {
    await service.stopMusic();
    return;
  }
  await service.playMusic(track, enabled: true, volume: musicVolume);
}

enum GilousSound {
  opening,
  startMatch,
  tile,
  valid,
  penalty,
  victory,
  defeat,
  tiebreakSound,
  rankUp,
  reward,
  tick,
}

class SoundService {
  SoundService([AudioPlayer? sfxPlayer, AudioPlayer? musicPlayer])
      : _sfxPlayer = sfxPlayer,
        _musicPlayer = musicPlayer;

  AudioPlayer? _sfxPlayer;
  AudioPlayer? _musicPlayer;
  String? _currentMusic;

  /// Cache de résolution des assets audio par nom de base (sans extension).
  /// Les fichiers sont fournis par le propriétaire (mp3 de préférence, ogg
  /// accepté, wav toléré) : un fichier absent ne fait jamais planter le jeu,
  /// le son correspondant est simplement muet.
  final Map<String, String?> _resolvedPaths = <String, String?>{};

  Future<String?> _resolveAsset(String baseName) async {
    if (_resolvedPaths.containsKey(baseName)) {
      return _resolvedPaths[baseName];
    }
    for (final ext in const <String>['mp3', 'ogg', 'wav']) {
      final path = 'audio/$baseName.$ext';
      try {
        await rootBundle.load('assets/$path');
        _resolvedPaths[baseName] = path;
        return path;
      } catch (_) {
        // Pas de fichier avec cette extension : essayer la suivante.
      }
    }
    _resolvedPaths[baseName] = null;
    return null;
  }

  Future<void> play(GilousSound sound, {required bool enabled, double volume = 1.0}) async {
    if (!enabled) return;
    final baseName = switch (sound) {
      GilousSound.opening => 'opening',
      GilousSound.startMatch => 'start_match',
      GilousSound.tile => 'tile',
      GilousSound.valid => 'valid',
      GilousSound.penalty => 'penalty',
      GilousSound.victory => 'victory',
      GilousSound.defeat => 'defeat',
      GilousSound.tiebreakSound => 'tiebreak_sound',
      GilousSound.rankUp => 'rank_up',
      GilousSound.reward => 'reward',
      GilousSound.tick => 'tick',
    };
    final assetPath = await _resolveAsset(baseName);
    if (assetPath == null) return; // Fichier non fourni : silence, pas d'erreur.
    try {
      _sfxPlayer ??= AudioPlayer();
      await _sfxPlayer!.setVolume(volume.clamp(0.0, 1.0));
      await _sfxPlayer!.stop();
      await _sfxPlayer!.play(AssetSource(assetPath));
    } catch (_) {
      // Ignore les environnements sans plugin audio (ex: tests widget headless).
    }
  }

  Future<void> playMusic(String musicName, {required bool enabled, double volume = 1.0}) async {
    if (!enabled) {
      await stopMusic();
      return;
    }
    final baseName =
        musicName == 'tiebreak' ? 'tiebreak_music' : 'main_music';
    final assetPath = await _resolveAsset(baseName);
    if (assetPath == null) {
      _currentMusic = null;
      return; // Musique non fournie : silence, pas d'erreur.
    }
    try {
      _musicPlayer ??= AudioPlayer();
      await _musicPlayer!.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer!.setVolume(volume.clamp(0.0, 1.0));
      if (_currentMusic == musicName) return; // Même piste : volume seul mis à jour.
      await _musicPlayer!.stop();
      await _musicPlayer!.play(AssetSource(assetPath));
      _currentMusic = musicName;
    } catch (_) {}
  }

  Future<void> setMusicVolume(double volume) async {
    try {
      await _musicPlayer?.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    _currentMusic = null;
    try {
      await _musicPlayer?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _sfxPlayer?.dispose();
      await _musicPlayer?.dispose();
    } catch (_) {}
    _sfxPlayer = null;
    _musicPlayer = null;
    _currentMusic = null;
  }
}

