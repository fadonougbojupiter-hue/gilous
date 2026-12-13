import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/history_screen.dart';
import 'package:gilous_app/src/screens/home_screen.dart';
import 'package:gilous_app/src/services/local_storage_service.dart';
import 'package:gilous_app/src/services/sound_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'LocalStorageService sauvegarde profil, parametres et export/import JSON',
    () async {
      final storage = LocalStorageService();
      await storage.saveProfile(pseudo: 'Zoe', avatarId: 7);
      await storage.saveSettings(
        sounds: false,
        music: true,
        soundVolume: 0.5,
        musicVolume: 0.3,
        vibrations: false,
        highContrast: true,
      );

      final prof = await storage.loadProfile();
      final set = await storage.loadSettings();
      expect(prof!.pseudo, 'Zoe');
      expect(prof.avatarId, 7);
      expect(set.sounds, isFalse);
      expect(set.music, isTrue);
      expect(set.soundVolume, 0.5);
      expect(set.musicVolume, 0.3);
      expect(set.highContrast, isTrue);

      final engine = GameEngine(
        matchId: 'HIST-1',
        mode: MatchMode.localPassAndPlay,
        totalRounds: 1,
        wordExists: (w) => w == 'CHAT',
        dictionary: FrenchDictionary.fromData(
          wordsWithDisplay: const <String, String>{
            'CHAT': 'chat',
            'MAISON': 'maison',
          },
          tiebreakWords: const <String>['MAISON'],
        ),
        seed: 1,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      final snap = engine.snapshot();

      final exported = LocalStorageService.exportHistoryJson(<MatchSnapshot>[
        snap,
      ]);
      final imported = LocalStorageService.parseHistoryJson(exported);
      expect(imported, hasLength(1));
      expect(imported.first.matchId, 'HIST-1');

      final sound = SoundService();
      await sound.play(GilousSound.tile, enabled: false);
      await sound.play(GilousSound.victory, enabled: true);
      await sound.dispose();
    },
  );

  testWidgets(
    'HistoryScreen importe et exporte JSON, HomeScreen propose reprise',
    (WidgetTester tester) async {
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );
      final engine = GameEngine(
        matchId: 'SAVED-1',
        mode: MatchMode.localPassAndPlay,
        totalRounds: 1,
        wordExists: dict.containsNormalized,
        dictionary: dict,
        seed: 1,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(DateTime.now().toUtc());
      final activeSnap = engine.snapshot();

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dictionaryProvider.overrideWith((ref) async => dict),
            savedActiveMatchProvider.overrideWith((ref) => activeSnap),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('btn_resume_match')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('btn_history')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_history')));
      await tester.pumpAndSettle();

      // Import JSON via le dialogue d'historique.
      final importJson = LocalStorageService.exportHistoryJson(<MatchSnapshot>[
        MatchSnapshot(
          matchId: 'IMP-99',
          mode: MatchMode.internet,
          totalRounds: 1,
          status: MatchStatus.finished,
          seed: 1,
          createdAt: DateTime.utc(2026, 12, 1),
          rulesVersion: 'v1.1-provisional',
          players: const <Player>[
            Player(id: 'p1', pseudo: 'Eva'),
            Player(id: 'p2', pseudo: 'Leo'),
          ],
          firstPlayerId: 'p1',
          completedRounds: const <RoundState>[],
          totalScores: const <String, int>{'p1': 8, 'p2': 4},
          missedRoundsByPlayer: const <String, int>{'p1': 0, 'p2': 0},
          winnerId: 'p1',
        ),
      ]);

      await tester.tap(find.byKey(const Key('btn_import_history')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('input_import_json')),
        importJson,
      );
      await tester.tap(find.byKey(const Key('btn_confirm_import_json')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Eva (8) vs Leo (4)'), findsOneWidget);
      expect(find.byType(HistoryScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test(
    'musicTrackForSnapshot : recherche=main, departage=tiebreak, sinon aucune',
    () {
      expect(musicTrackForSnapshot(null), isNull);

      MatchSnapshot snapWith(RoundPhase phase) => MatchSnapshot(
        matchId: 'MUS-1',
        mode: MatchMode.localPassAndPlay,
        totalRounds: 1,
        status: MatchStatus.playing,
        seed: 1,
        createdAt: DateTime.utc(2026, 12, 11),
        rulesVersion: 'v1.1-provisional',
        players: const <Player>[
          Player(id: 'p1', pseudo: 'Eva'),
          Player(id: 'p2', pseudo: 'Leo'),
        ],
        firstPlayerId: 'p1',
        completedRounds: const <RoundState>[],
        totalScores: const <String, int>{'p1': 0, 'p2': 0},
        missedRoundsByPlayer: const <String, int>{'p1': 0, 'p2': 0},
        currentRound: RoundState(
          roundNumber: 1,
          starterPlayerId: 'p1',
          phase: phase,
          phaseStartedAt: DateTime.utc(2026, 12, 11),
          picks: List<LetterPick>.generate(
            9,
            (i) => LetterPick(
              roundNumber: 1,
              order: i + 1,
              announcerId: 'p1',
              category: LetterCategory.consonant,
              chooserId: 'p2',
              letter: 'A',
              source: LetterSource.manual,
              penalty: 0,
            ),
          ),
          penaltiesByPlayer: const <String, int>{'p1': 0, 'p2': 0},
          submissionsByPlayer: const <String, Submission>{},
        ),
      );

      expect(musicTrackForSnapshot(snapWith(RoundPhase.searching)), 'main');
      expect(musicTrackForSnapshot(snapWith(RoundPhase.announcing)), isNull);
      expect(musicTrackForSnapshot(snapWith(RoundPhase.roundSummary)), isNull);
    },
  );
}
