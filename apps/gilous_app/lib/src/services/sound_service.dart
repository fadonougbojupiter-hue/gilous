import 'package:audioplayers/audioplayers.dart';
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

  Future<void> play(GilousSound sound, {required bool enabled, double volume = 1.0}) async {
    if (!enabled) return;
    final assetPath = switch (sound) {
      GilousSound.opening => 'audio/opening.wav',
      GilousSound.startMatch => 'audio/start_match.wav',
      GilousSound.tile => 'audio/tile.wav',
      GilousSound.valid => 'audio/valid.wav',
      GilousSound.penalty => 'audio/penalty.wav',
      GilousSound.victory => 'audio/victory.wav',
      GilousSound.defeat => 'audio/defeat.wav',
      GilousSound.tiebreakSound => 'audio/tiebreak_sound.wav',
      GilousSound.rankUp => 'audio/rank_up.wav',
      GilousSound.reward => 'audio/reward.wav',
      GilousSound.tick => 'audio/tick.wav',
    };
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
    final assetPath = musicName == 'tiebreak' ? 'audio/tiebreak_music.wav' : 'audio/main_music.wav';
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

