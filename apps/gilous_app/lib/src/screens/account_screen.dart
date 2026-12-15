import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/account_service.dart';
import '../services/sync_service.dart';
import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';
import 'admin_dashboard_screen.dart';
import 'tester_mode_screen.dart';

/// Écran Compte (thème Fantasy Royal) : création de compte, connexion,
/// mode invité par défaut, profil connecté, statut de synchro, déconnexion.
/// Sans configuration Supabase, affiche « service indisponible » et l'app
/// reste 100 % jouable hors ligne.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _pseudoController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _pseudoController.text = ref.read(profileProvider).pseudo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(syncServiceProvider).refreshPendingCount());
    });
  }

  @override
  void dispose() {
    _pseudoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    setState(() => _message = message);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _proposeLinkGuestProgress() async {
    final profile = ref.read(profileProvider);
    final pending = ref.read(syncServiceProvider).state.value.pendingCount;
    if (profile.matchesPlayed == 0 && pending == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rattacher ma progression à un compte'),
        content: const Text(
          'Vos parties jouées en invité seront envoyées à ce compte. '
          'La fusion est idempotente : aucun double crédit, et une '
          'progression supérieure ne sera jamais écrasée par une inférieure. '
          'Confirmer ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Rattacher'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      final ok = await ref.read(syncServiceProvider).linkGuestProgress();
      _showMessage(
        ok
            ? 'Progression rattachée au compte.'
            : 'Rattachement impossible pour l’instant (hors ligne ?). '
                  'Vos parties restent en attente sur cet appareil.',
      );
    });
  }

  Future<void> _signUp() async {
    final pseudo = _pseudoController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (pseudo.isEmpty || !email.contains('@') || password.length < 6) {
      _showMessage(
        'Pseudo requis, e-mail valide et mot de passe de 6 caractères minimum.',
      );
      return;
    }
    await _run(() async {
      final result = await ref
          .read(authServiceProvider)
          .signUp(email: email, password: password, pseudo: pseudo);
      _showMessage(result.message);
      if (result.ok) {
        ref.invalidate(accountRoleProvider);
        unawaited(ref.read(accountServiceProvider).touchLastActive());
        await ref.read(syncServiceProvider).syncNow();
        await _proposeLinkGuestProgress();
      }
    });
  }

  Future<void> _signIn() async {
    final email = _loginEmailController.text.trim();
    final password = _loginPasswordController.text;
    if (!email.contains('@') || password.isEmpty) {
      _showMessage('E-mail et mot de passe requis.');
      return;
    }
    await _run(() async {
      final result = await ref
          .read(authServiceProvider)
          .signIn(email: email, password: password);
      _showMessage(result.message);
      if (result.ok) {
        ref.invalidate(accountRoleProvider);
        unawaited(ref.read(accountServiceProvider).touchLastActive());
        await ref.read(syncServiceProvider).syncNow();
        await _proposeLinkGuestProgress();
      }
    });
  }

  Future<void> _forgotPassword() async {
    final emailController = TextEditingController(
      text: _loginEmailController.text.trim().isNotEmpty
          ? _loginEmailController.text.trim()
          : _emailController.text.trim(),
    );
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mot de passe oublié'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Saisissez l’adresse e-mail de votre compte. Si un compte '
              'existe avec cet e-mail, un lien de réinitialisation sera '
              'envoyé. Le lien s’ouvre dans la version Web de l’application.',
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('txt_reset_email'),
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Adresse e-mail'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            key: const Key('btn_send_reset_email'),
            onPressed: () =>
                Navigator.of(context).pop(emailController.text.trim()),
            child: const Text('Envoyer le lien'),
          ),
        ],
      ),
    );
    if (email == null || !mounted) return;
    await _run(() async {
      final result = await ref.read(authServiceProvider).resetPassword(email);
      _showMessage(result.message);
    });
  }

  void _openTesterMode() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TesterModeScreen()));
  }

  void _openAdminDashboard() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminDashboardScreen()),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer mon compte ?'),
        content: const Text(
          'Votre compte, votre progression en ligne et vos événements '
          'seront définitivement supprimés. Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() async {
      final result = await ref.read(authServiceProvider).deleteAccount();
      _showMessage(result.message);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authServiceProvider);
    final profile = ref.watch(profileProvider);
    final sync = ref.watch(syncServiceProvider);
    final role = ref.watch(accountRoleProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Compte')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SyncStatusPanel(sync: sync, busy: _busy),
              const SizedBox(height: 16),
              if (!auth.isConfigured)
                const GilousPanel(
                  child: Text(
                    'Service indisponible : aucun serveur de compte n’est '
                    'configuré pour cette version. Vous jouez en invité, '
                    'hors ligne, sans rien perdre.',
                    key: Key('txt_account_unavailable'),
                  ),
                )
              else if (auth.isSignedIn)
                _ConnectedPanel(
                  email: auth.currentEmail ?? '',
                  profile: profile,
                  busy: _busy,
                  onTesterMode: role?.canUseTesterUnlocks == true
                      ? _openTesterMode
                      : null,
                  onAdminDashboard: role == AccountRole.admin
                      ? _openAdminDashboard
                      : null,
                  onSignOut: () => _run(() async {
                    await auth.signOut();
                    ref.invalidate(accountRoleProvider);
                    await sync.refreshPendingCount();
                    _showMessage('Déconnecté. Mode invité réactivé.');
                  }),
                  onDeleteAccount: _confirmDeleteAccount,
                  onLinkGuest: _proposeLinkGuestProgress,
                )
              else ...[
                _GuestForms(
                  pseudoController: _pseudoController,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  loginEmailController: _loginEmailController,
                  loginPasswordController: _loginPasswordController,
                  busy: _busy,
                  onSignUp: _signUp,
                  onSignIn: _signIn,
                  onForgotPassword: _forgotPassword,
                ),
                if (profile.matchesPlayed > 0) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const Key('btn_link_guest'),
                    onPressed: _busy
                        ? null
                        : () => _showMessage(
                            'Connectez-vous ou créez un compte ci-dessus, '
                            'puis confirmez le rattachement de votre '
                            'progression.',
                          ),
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('Rattacher ma progression à un compte'),
                  ),
                ],
              ],
              if (_message != null) ...[
                const SizedBox(height: 16),
                Text(
                  _message!,
                  key: const Key('txt_account_message'),
                  style: const TextStyle(color: GilousColors.goldLight),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Le jeu reste entièrement jouable hors ligne, en invité. '
                'Internet n’est jamais obligatoire pour jouer.',
                style: TextStyle(color: GilousColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStatusPanel extends StatelessWidget {
  const _SyncStatusPanel({required this.sync, required this.busy});
  final SyncService sync;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SyncUiState>(
      valueListenable: sync.state,
      builder: (context, state, _) => GilousPanel(
        child: Row(
          children: [
            Icon(
              state.status == SyncStatus.synced
                  ? Icons.cloud_done_rounded
                  : state.status == SyncStatus.error
                  ? Icons.cloud_off_rounded
                  : state.status == SyncStatus.syncing
                  ? Icons.cloud_upload_rounded
                  : Icons.cloud_queue_rounded,
              color: GilousColors.goldLight,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                state.label,
                key: const Key('txt_sync_status'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              key: const Key('btn_sync_retry'),
              tooltip: 'Nouvel essai de synchronisation',
              onPressed: busy ? null : () => unawaited(sync.syncNow()),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestForms extends StatelessWidget {
  const _GuestForms({
    required this.pseudoController,
    required this.emailController,
    required this.passwordController,
    required this.loginEmailController,
    required this.loginPasswordController,
    required this.busy,
    required this.onSignUp,
    required this.onSignIn,
    required this.onForgotPassword,
  });

  final TextEditingController pseudoController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController loginEmailController;
  final TextEditingController loginPasswordController;
  final bool busy;
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;
  final VoidCallback onForgotPassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Créer un compte',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pseudoController,
                maxLength: 20,
                decoration: const InputDecoration(labelText: 'Pseudo'),
              ),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe (6 caractères minimum)',
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                key: const Key('btn_signup'),
                onPressed: busy ? null : onSignUp,
                child: const Text('Créer mon compte'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Se connecter',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: loginEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              TextField(
                controller: loginPasswordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mot de passe'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                key: const Key('btn_signin'),
                onPressed: busy ? null : onSignIn,
                child: const Text('Se connecter'),
              ),
              TextButton(
                key: const Key('btn_forgot_password'),
                onPressed: onForgotPassword,
                child: const Text('Mot de passe oublié'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConnectedPanel extends StatelessWidget {
  const _ConnectedPanel({
    required this.email,
    required this.profile,
    required this.busy,
    required this.onSignOut,
    required this.onDeleteAccount,
    required this.onLinkGuest,
    this.onTesterMode,
    this.onAdminDashboard,
  });

  final String email;
  final PlayerProfile profile;
  final bool busy;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;
  final VoidCallback onLinkGuest;
  final VoidCallback? onTesterMode;
  final VoidCallback? onAdminDashboard;

  @override
  Widget build(BuildContext context) {
    return GilousPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GilousAvatarCircle(
                avatar: avatarById(profile.avatarId),
                size: 56,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.pseudo,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      email,
                      style: const TextStyle(color: GilousColors.textMuted),
                    ),
                  ],
                ),
              ),
              GilousRankBadge(
                label: profile.rank.label,
                color: gilousRankColor(profile.rank),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Niveau ${profile.level} • XP ${profile.xp} • PR ${profile.pr}',
            style: const TextStyle(
              color: GilousColors.goldLight,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Parties : ${profile.matchesPlayed} • Victoires : '
            '${profile.matchesWon} • Défaites : ${profile.matchesLost} • '
            'Meilleur score : ${profile.bestScore}'
            '${profile.bestWord.isEmpty ? '' : ' • Meilleur mot : ${profile.bestWord}'}',
            style: const TextStyle(color: GilousColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('btn_link_guest_connected'),
            onPressed: busy ? null : onLinkGuest,
            icon: const Icon(Icons.link_rounded),
            label: const Text('Rattacher ma progression à ce compte'),
          ),
          const SizedBox(height: 8),
          if (onTesterMode != null) ...<Widget>[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('btn_open_tester_mode'),
              onPressed: busy ? null : onTesterMode,
              icon: const Icon(Icons.science_rounded),
              label: const Text('Mode test'),
            ),
          ],
          if (onAdminDashboard != null) ...<Widget>[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('btn_open_admin_dashboard'),
              onPressed: busy ? null : onAdminDashboard,
              icon: const Icon(Icons.dashboard_rounded),
              label: const Text('Dashboard admin'),
            ),
          ],
          OutlinedButton.icon(
            key: const Key('btn_signout'),
            onPressed: busy ? null : onSignOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const Key('btn_delete_account'),
            onPressed: busy ? null : onDeleteAccount,
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Supprimer mon compte'),
          ),
        ],
      ),
    );
  }
}
