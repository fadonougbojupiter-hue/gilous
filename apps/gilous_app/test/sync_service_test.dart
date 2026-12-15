import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/account_screen.dart';
import 'package:gilous_app/src/services/auth_service.dart';
import 'package:gilous_app/src/services/local_storage_service.dart';
import 'package:gilous_app/src/services/progression_service.dart';
import 'package:gilous_app/src/services/sync_event.dart';
import 'package:gilous_app/src/services/sync_service.dart';
import 'package:gilous_app/src/state/app_state.dart' hide PlayerProfile;
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

/// Faux service d'authentification pour les tests hors ligne (aucun réseau).
class FakeAuthService extends AuthService {
  FakeAuthService({required bool signedIn, bool configured = true})
      : _signedIn = signedIn,
        super(configuredOverride: configured);

  final bool _signedIn;

  @override
  bool get isSignedIn => _signedIn;

  @override
  String? get currentUserId => _signedIn ? 'uid-test-1' : null;

  @override
  String? get currentEmail => _signedIn ? 'joueur@test.fr' : null;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream<AuthState>.empty();
}

/// Fausse passerelle serveur : simule l'idempotence SQL sur `id_client`.
class FakeSyncGateway implements SyncGateway {
  final List<Map<String, dynamic>> applied = <Map<String, dynamic>>[];
  final Set<String> serverAppliedIds = <String>{};
  int applyCalls = 0;
  bool fail = false;
  Map<String, dynamic>? profileToReturn;

  @override
  Future<Map<String, dynamic>?> applyEvent(
    Map<String, dynamic> payload,
  ) async {
    applyCalls++;
    if (fail) throw StateError('reseau coupe (simule)');
    final id = payload['id_client'] as String;
    if (!serverAppliedIds.contains(id)) {
      serverAppliedIds.add(id);
      applied.add(payload);
    }
    return profileToReturn;
  }

  @override
  Future<Map<String, dynamic>?> fetchProfile() async => profileToReturn;
}

PlayerProfile makeProfile({
  String pseudo = 'Alice',
  int xp = 100,
  int level = 2,
  int pr = 10,
  int matchesPlayed = 3,
  int matchesWon = 2,
  int matchesLost = 1,
  int bestScore = 42,
  String bestWord = 'MAISON',
  int currentWinStreak = 1,
  int bestWinStreak = 2,
}) {
  return PlayerProfile(
    pseudo: pseudo,
    avatarId: 1,
    frameId: 1,
    titleId: 1,
    themeId: 1,
    xp: xp,
    level: level,
    pr: pr,
    rank: RankManager.calculateRankFromPr(pr),
    currentWinStreak: currentWinStreak,
    bestWinStreak: bestWinStreak,
    matchesPlayed: matchesPlayed,
    matchesWon: matchesWon,
    matchesLost: matchesLost,
    bestScore: bestScore,
    bestWord: bestWord,
    totalWordsFound: 10,
    totalTiebreakVictories: 0,
    unlockedThemeIds: const <int>{1},
    unlockedAvatarIds: const <int>{1},
    unlockedFrameIds: const <int>{1},
    unlockedTitleIds: const <int>{1},
    unlockedEffectIds: const <int>{},
  );
}

MatchSnapshot makeSnapshot({
  MatchMode mode = MatchMode.localPassAndPlay,
  MatchStatus status = MatchStatus.finished,
  String? winnerId = 'p1',
  List<Player> players = const <Player>[
    Player(id: 'p1', pseudo: 'Alice'),
    Player(id: 'p2', pseudo: 'Bob'),
  ],
  Map<String, int> totalScores = const <String, int>{'p1': 30, 'p2': 12},
}) {
  final at = DateTime.utc(2026, 12, 14);
  return MatchSnapshot(
    matchId: 'SYNC-TEST-1',
    mode: mode,
    totalRounds: 1,
    status: status,
    seed: 7,
    createdAt: at,
    rulesVersion: 'v1.1-provisional',
    players: players,
    firstPlayerId: 'p1',
    completedRounds: <RoundState>[
      RoundState(
        roundNumber: 1,
        starterPlayerId: 'p1',
        phase: RoundPhase.roundSummary,
        phaseStartedAt: at,
        picks: const <LetterPick>[],
        penaltiesByPlayer: const <String, int>{'p1': 2, 'p2': 0},
        submissionsByPlayer: <String, Submission>{
          'p1': Submission(
            roundNumber: 1,
            playerId: 'p1',
            rawWord: 'maison',
            normalizedWord: 'MAISON',
            valid: true,
            points: 32,
            submittedAt: at,
          ),
        },
      ),
    ],
    totalScores: totalScores,
    missedRoundsByPlayer: const <String, int>{'p1': 0, 'p2': 0},
    winnerId: winnerId,
  );
}

SyncEvent makeEvent(String idClient) {
  return SyncEvent(
    idClient: idClient,
    payload: <String, dynamic>{
      'id_client': idClient,
      'kind': 'match',
      'pseudo': 'Alice',
      'mode': 'local',
      'result': 'win',
      'score': 30,
      'rounds': 1,
      'max_word_length': 6,
      'best_word': 'MAISON',
      'has_penalty': true,
      'penalties': -2,
      'bot_level': 0,
      'is_against_human': false,
      'win_streak': 1,
      'is_tiebreak_victory': false,
      'played_at': DateTime.utc(2026, 12, 14).toIso8601String(),
    },
    createdAt: DateTime.utc(2026, 12, 14),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SyncEventFactory (faits uniquement, jamais d\'XP brute)', () {
    test('payload victoire locale : faits extraits du snapshot', () {
      final payload = SyncEventFactory.payloadFor(
        makeSnapshot(),
        'p1',
        pseudo: 'Alice',
        winStreak: 2,
        idClient: '11111111-1111-4111-8111-111111111111',
      );
      expect(payload['id_client'], '11111111-1111-4111-8111-111111111111');
      expect(payload['kind'], 'match');
      expect(payload['mode'], 'local');
      expect(payload['result'], 'win');
      expect(payload['score'], 30);
      expect(payload['max_word_length'], 6);
      expect(payload['best_word'], 'MAISON');
      expect(payload['has_penalty'], isTrue);
      expect(payload['penalties'], 2);
      expect(payload['bot_level'], isNull); // hors bot : null, pas 1
      expect(payload['is_against_human'], isFalse);
      expect(payload['win_streak'], 2);
      // Aucun XP/PR/niveau fourni par le client : le serveur recalcule.
      expect(payload.containsKey('xp'), isFalse);
      expect(payload.containsKey('pr'), isFalse);
      expect(payload.containsKey('level'), isFalse);
    });

    test('defaite, nul, abandon et mode bot', () {
      final loss = SyncEventFactory.payloadFor(
        makeSnapshot(winnerId: 'p2'),
        'p1',
        pseudo: 'Alice',
        winStreak: 0,
      );
      expect(loss['result'], 'loss');

      final draw = SyncEventFactory.payloadFor(
        makeSnapshot(winnerId: null),
        'p1',
        pseudo: 'Alice',
        winStreak: 0,
      );
      expect(draw['result'], 'draw');

      final abandon = SyncEventFactory.payloadFor(
        makeSnapshot(status: MatchStatus.forfeited, winnerId: 'p2'),
        'p1',
        pseudo: 'Alice',
        winStreak: 0,
      );
      expect(abandon['result'], 'abandon');

      final bot = SyncEventFactory.payloadFor(
        makeSnapshot(
          players: const <Player>[
            Player(id: 'p1', pseudo: 'Alice'),
            Player(id: 'b1', pseudo: 'Bot (1)'),
          ],
          totalScores: const <String, int>{'p1': 30, 'b1': 12},
        ),
        'p1',
        pseudo: 'Alice',
        winStreak: 1,
      );
      expect(bot['mode'], 'bot');
      expect(bot['bot_level'], 1);
    });

    test('bot niveau 3 : bot_level reel transmis (pas 1 en dur)', () {
      final payload = SyncEventFactory.payloadFor(
        makeSnapshot(
          players: const <Player>[
            Player(id: 'p1', pseudo: 'Alice'),
            Player(id: 'b1', pseudo: 'Bot (niveau 3)'),
          ],
          totalScores: const <String, int>{'p1': 30, 'b1': 12},
        ),
        'p1',
        pseudo: 'Alice',
        winStreak: 1,
      );
      expect(payload['mode'], 'bot');
      expect(payload['bot_level'], 3);
    });

    test('wifi et bluetooth : bot_level null', () {
      for (final mode in [MatchMode.wifiLocal, MatchMode.bluetooth]) {
        final payload = SyncEventFactory.payloadFor(
          makeSnapshot(mode: mode),
          'p1',
          pseudo: 'Alice',
          winStreak: 0,
        );
        expect(payload['bot_level'], isNull);
      }
    });
    test('newClientId genere des UUID v4 uniques', () {
      final a = newClientId();
      final b = newClientId();
      expect(a, isNot(b));
      expect(a.length, 36);
      expect(a[14], '4'); // version 4
      expect('89ab'.contains(a[19]), isTrue); // variante RFC 4122
    });
  });

  group('File locale offline-first (Drift + miroir)', () {
    test('enqueue -> en attente -> synced ; compteur de tentatives', () async {
      final storage = LocalStorageService();
      await storage.enqueueSyncEvent(makeEvent('evt-1'));
      await storage.enqueueSyncEvent(makeEvent('evt-2'));

      var pending = await storage.loadPendingSyncEvents();
      expect(pending.map((e) => e.idClient), containsAll(<String>['evt-1', 'evt-2']));
      expect(pending.every((e) => !e.isSynced), isTrue);

      await storage.incrementSyncEventAttempts('evt-1');
      var all = await storage.loadSyncEvents();
      expect(all.firstWhere((e) => e.idClient == 'evt-1').attempts, 1);

      await storage.markSyncEventSynced('evt-1', DateTime.utc(2026, 12, 14));
      pending = await storage.loadPendingSyncEvents();
      expect(pending.map((e) => e.idClient), <String>['evt-2']);
    });

    test('la file survit a une nouvelle instance (reouverture app)', () async {
      final storage = LocalStorageService();
      await storage.enqueueSyncEvent(makeEvent('evt-reopen'));
      await storage.saveFullProfile(makeProfile(pseudo: 'Reopen'));

      // Meme instance : profil intact (Drift fichier en production).
      final profile = await storage.loadProfile();
      expect(profile?.pseudo, 'Reopen');
      // Nouvelle instance (DB memoire en test) : la file survit via le
      // miroir SharedPreferences, comme sur Web apres redemarrage.
      final reopened = LocalStorageService();
      final pending = await reopened.loadPendingSyncEvents();
      expect(pending.map((e) => e.idClient), contains('evt-reopen'));
    });
  });

  group('SyncService avec passerelle simulee', () {
    test('succes : pousse, marque synced, reconcilie sans jamais retrograder',
        () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile(xp: 100, pr: 10));
      await storage.enqueueSyncEvent(makeEvent('evt-ok'));

      final gateway = FakeSyncGateway()
        ..profileToReturn = <String, dynamic>{
          'pseudo': 'Alice',
          'xp': 250,
          'level': 3,
          'pr': 40,
          'rank': 'bronze',
          'current_win_streak': 2,
          'best_win_streak': 2,
          'matches': 4,
          'wins': 3,
          'losses': 1,
          'best_score': 30,
          'best_word': 'MAISON',
        };
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: true),
        gateway: gateway,
      );
      addTearDown(sync.dispose);

      await sync.syncNow();

      expect(gateway.applied.map((p) => p['id_client']), <String>['evt-ok']);
      expect(await storage.loadPendingSyncEvents(), isEmpty);
      expect(sync.state.value.status, SyncStatus.synced);
      expect(sync.state.value.pendingCount, 0);

      final merged = await storage.loadProfile();
      expect(merged!.xp, 250); // serveur superieur : adopte
      expect(merged.pr, 40);
      expect(merged.matchesPlayed, 4);
      expect(merged.bestScore, 42); // local superieur : conserve
    });

    test('reseau coupe pendant la synchro : rien perdu, reprise propre',
        () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile());
      await storage.enqueueSyncEvent(makeEvent('evt-retry'));

      final gateway = FakeSyncGateway()..fail = true;
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: true),
        gateway: gateway,
      );
      addTearDown(sync.dispose);

      await sync.syncNow();
      expect(sync.state.value.status, SyncStatus.error);
      expect(sync.state.value.label, contains('nouvel essai'));
      var pending = await storage.loadPendingSyncEvents();
      expect(pending.map((e) => e.idClient), <String>['evt-retry']);
      expect(pending.single.attempts, 1);

      // Retour du reseau : le meme evenement est renvoye une seule fois.
      gateway.fail = false;
      await sync.syncNow();
      expect(gateway.applied.map((p) => p['id_client']), <String>['evt-retry']);
      expect(await storage.loadPendingSyncEvents(), isEmpty);
      expect(sync.state.value.status, SyncStatus.synced);

      // Deuxieme synchro : plus rien a pousser (pas de double credit).
      final callsBefore = gateway.applyCalls;
      await sync.syncNow();
      expect(gateway.applyCalls, callsBefore);
    });

    test('invité : aucun appel reseau, compteur en attente visible', () async {
      final storage = LocalStorageService();
      await storage.enqueueSyncEvent(makeEvent('evt-guest'));
      final gateway = FakeSyncGateway();
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: false),
        gateway: gateway,
      );
      addTearDown(sync.dispose);

      await sync.syncNow();
      expect(gateway.applyCalls, 0);
      expect(sync.state.value.status, SyncStatus.guest);
      expect(sync.state.value.pendingCount, 1);
      expect(sync.state.value.label, contains('Invité'));
    });

    test('service non configure : etat indisponible, jeu local intact', () async {
      final storage = LocalStorageService();
      await storage.enqueueSyncEvent(makeEvent('evt-off'));
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: false, configured: false),
        gateway: FakeSyncGateway(),
      );
      addTearDown(sync.dispose);

      await sync.syncNow();
      expect(sync.state.value.status, SyncStatus.unavailable);
      expect(sync.state.value.label, 'Service indisponible');
      expect(await storage.loadPendingSyncEvents(), hasLength(1));
    });

    test('rattachement invité sans historique : événement synthétique poussé',
        () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile(matchesPlayed: 5, matchesWon: 3));
      final gateway = FakeSyncGateway();
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: true),
        gateway: gateway,
      );
      addTearDown(sync.dispose);

      final ok = await sync.linkGuestProgress();
      expect(ok, isTrue);
      expect(gateway.applied, hasLength(1));
      expect(gateway.applied.single['kind'], 'match');
      expect(await storage.loadPendingSyncEvents(), isEmpty);
    });

    test('rattachement refuse hors session', () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile());
      final sync = SyncService(
        storage: storage,
        auth: FakeAuthService(signedIn: false),
        gateway: FakeSyncGateway(),
      );
      addTearDown(sync.dispose);
      expect(await sync.linkGuestProgress(), isFalse);
    });
  });

  group('mergeProfiles (regle du max)', () {
    test('ne retrograde jamais une progression locale superieure', () {
      final local = makeProfile(
        xp: 900,
        level: 8,
        pr: 320,
        matchesPlayed: 20,
        matchesWon: 15,
        bestScore: 99,
        bestWord: 'EXCELLENT',
        bestWinStreak: 6,
      );
      final merged = SyncService.mergeProfiles(local, <String, dynamic>{
        'pseudo': 'Alice',
        'xp': 100,
        'level': 2,
        'pr': 10,
        'matches': 3,
        'wins': 2,
        'losses': 1,
        'best_score': 30,
        'best_word': 'CHAT',
        'best_win_streak': 2,
        'current_win_streak': 0,
      });
      expect(merged.xp, 900);
      expect(merged.level, 8);
      expect(merged.pr, 320);
      expect(merged.matchesPlayed, 20);
      expect(merged.bestScore, 99);
      expect(merged.bestWord, 'EXCELLENT');
      expect(merged.bestWinStreak, 6);
      expect(merged.rank, RankManager.calculateRankFromPr(320));
    });

    test('adopte les valeurs serveur superieures et le pseudo serveur', () {
      final local = makeProfile(xp: 50, pr: 5, bestWord: 'CHAT');
      final merged = SyncService.mergeProfiles(local, <String, dynamic>{
        'pseudo': 'AliceServeur',
        'xp': 700,
        'level': 6,
        'pr': 650,
        'matches': 30,
        'wins': 20,
        'losses': 10,
        'best_score': 80,
        'best_word': 'EXCELLENT',
        'best_win_streak': 9,
        'current_win_streak': 4,
      });
      expect(merged.pseudo, 'AliceServeur');
      expect(merged.xp, 700);
      expect(merged.pr, 650);
      expect(merged.rank, RankManager.calculateRankFromPr(650));
      expect(merged.bestWord, 'EXCELLENT');
      expect(merged.currentWinStreak, 4);
    });
  });

  group('Anti-abus XP local (miroir du plafond serveur)', () {
    // Payload dont l'XP brute vaut 155 : 20 + 30 (victoire) + 40 (humain)
    // + 25 (mot de 9) + 40 (serie 10).
    SyncEvent grosMatch(String id, {bool isTest = false}) {
      return SyncEvent(
        idClient: id,
        payload: <String, dynamic>{
          'id_client': id,
          'kind': 'match',
          'pseudo': 'Alice',
          'mode': 'internet',
          'result': 'win',
          'score': 30,
          'rounds': 1,
          'max_word_length': 9,
          'best_word': 'EXCELLENT',
          'has_penalty': false,
          'penalties': 0,
          'bot_level': null,
          'is_against_human': true,
          'win_streak': 10,
          'is_tiebreak_victory': false,
          'is_test': isTest,
          'played_at': DateTime.now().toUtc().toIso8601String(),
        },
        createdAt: DateTime.now().toUtc(),
      );
    }

    MatchSnapshot botSnapshot() => makeSnapshot(
          players: const [
            Player(id: 'p1', pseudo: 'Alice'),
            Player(id: 'b1', pseudo: 'Bot (niveau 3)'),
          ],
          totalScores: const {'p1': 30, 'b1': 12},
        );

    test('plafond atteint apres 16 gros matchs du jour : dailyCapReached', () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile());
      for (var i = 0; i < 16; i++) {
        await storage.enqueueSyncEvent(grosMatch('seed-$i'));
      }
      final result = await ProgressionService(storage)
          .applyMatchResult(botSnapshot(), 'p1');
      expect(result.dailyCapReached, isTrue);
    });

    test('les matchs is_test ne comptent ni dans le plafond ni dans le nombre', () async {
      final storage = LocalStorageService();
      await storage.saveFullProfile(makeProfile());
      for (var i = 0; i < 16; i++) {
        await storage.enqueueSyncEvent(grosMatch('seed-test-$i', isTest: true));
      }
      final result = await ProgressionService(storage)
          .applyMatchResult(botSnapshot(), 'p1');
      expect(result.dailyCapReached, isFalse);
    });
  });
  group('AccountScreen (repli invité sans configuration)', () {
    testWidgets('affiche le panneau service indisponible', (tester) async {
      final storage = LocalStorageService();
      final auth = FakeAuthService(signedIn: false, configured: false);
      final sync = SyncService(
        storage: storage,
        auth: auth,
        gateway: FakeSyncGateway(),
      );
      addTearDown(sync.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            localStorageProvider.overrideWithValue(storage),
            authServiceProvider.overrideWithValue(auth),
            syncServiceProvider.overrideWithValue(sync),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('txt_account_unavailable')), findsOneWidget);
      expect(find.byKey(const Key('txt_sync_status')), findsOneWidget);
    });

    testWidgets('invité configuré : formulaires inscription/connexion visibles',
        (tester) async {
      final storage = LocalStorageService();
      final auth = FakeAuthService(signedIn: false);
      final sync = SyncService(
        storage: storage,
        auth: auth,
        gateway: FakeSyncGateway(),
      );
      addTearDown(sync.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            localStorageProvider.overrideWithValue(storage),
            authServiceProvider.overrideWithValue(auth),
            syncServiceProvider.overrideWithValue(sync),
          ],
          child: const MaterialApp(home: AccountScreen()),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('btn_signup')), findsOneWidget);
      expect(find.byKey(const Key('btn_signin')), findsOneWidget);
      expect(find.byKey(const Key('btn_forgot_password')), findsOneWidget);
    });
  });
}
