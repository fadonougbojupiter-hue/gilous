import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/account_service.dart';
import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';

/// Dashboard admin (role `admin` uniquement, verifie cote client ici et
/// cote serveur par la RPC `admin_dashboard_stats`) : agregats uniquement,
/// aucune donnee personnelle, parties de test (`is_test = true`) exclues
/// cote serveur. Graphiques simples sans dependance supplementaire.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _period = '30d';
  late Future<AdminDashboardStats?> _future;

  static const List<String> _periods = <String>['1d', '7d', '30d', '90d'];

  @override
  void initState() {
    super.initState();
    _future = _fetch(_period);
  }

  Future<AdminDashboardStats?> _fetch(String period) {
    return ref.read(accountServiceProvider).fetchAdminStats(period);
  }

  void _selectPeriod(String period) {
    if (period == _period) return;
    setState(() {
      _period = period;
      _future = _fetch(period);
    });
  }

  void _refresh() {
    setState(() {
      _future = _fetch(_period);
    });
  }

  Widget _buildRestricted() {
    return const GilousPanel(
      child: Text(
        'Accès réservé au rôle admin. Si vous administrez '
        'l\'application, demandez l\'attribution du rôle admin à votre '
        'compte (côté serveur uniquement).',
        key: Key('txt_admin_restricted'),
      ),
    );
  }

  Widget _statRow(String label, int value, Key key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label)),
          Text(
            '$value',
            key: key,
            style: const TextStyle(
              color: GilousColors.goldLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barRow(String label, int value, int maxValue) {
    final factor = maxValue == 0 ? 0.0 : value / maxValue;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              Text('$value'),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              color: Colors.white.withValues(alpha: 0.12),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: factor.clamp(0.0, 1.0),
                child: Container(color: GilousColors.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _maxOf(Map<String, int> values) {
    var maxValue = 0;
    for (final entry in values.entries) {
      if (entry.value > maxValue) maxValue = entry.value;
    }
    return maxValue;
  }

  Widget _buildDashboard(AdminDashboardStats stats) {
    final maxPlatform = _maxOf(stats.installsByPlatform);
    final maxMode = _maxOf(stats.matchesByMode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final p in _periods)
              ChoiceChip(
                key: Key('period_$p'),
                label: Text(p),
                selected: _period == p,
                onSelected: (_) => _selectPeriod(p),
              ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('btn_admin_refresh'),
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Actualiser'),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.people_rounded,
                title: 'Comptes',
              ),
              _statRow(
                'Total des comptes',
                stats.accountsTotal,
                const Key('txt_admin_accounts_total'),
              ),
              _statRow(
                'Nouveaux (période)',
                stats.accountsNewPeriod,
                const Key('txt_admin_accounts_new_period'),
              ),
              _statRow(
                'Nouveaux aujourd\'hui',
                stats.accountsNewToday,
                const Key('txt_admin_accounts_new_today'),
              ),
              _statRow(
                'Nouveaux (7 jours)',
                stats.accountsNew7d,
                const Key('txt_admin_accounts_new_7d'),
              ),
              _statRow(
                'Nouveaux (30 jours)',
                stats.accountsNew30d,
                const Key('txt_admin_accounts_new_30d'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.bolt_rounded,
                title: 'Activité',
              ),
              _statRow(
                'Actifs aujourd\'hui',
                stats.activeToday,
                const Key('txt_admin_active_today'),
              ),
              _statRow(
                'Actifs (7 jours)',
                stats.active7d,
                const Key('txt_admin_active_7d'),
              ),
              _statRow(
                'Actifs (30 jours)',
                stats.active30d,
                const Key('txt_admin_active_30d'),
              ),
              if (stats.lastKnownActivity != null)
                Text(
                  'Dernière activité connue : ${stats.lastKnownActivity}',
                  style: const TextStyle(
                    color: GilousColors.textMuted,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.devices_rounded,
                title: 'Installations',
              ),
              _statRow(
                'Total des installations',
                stats.installsTotal,
                const Key('txt_admin_installs_total'),
              ),
              _statRow(
                'Nouvelles aujourd\'hui',
                stats.installsNewToday,
                const Key('txt_admin_installs_new_today'),
              ),
              _statRow(
                'Nouvelles (7 jours)',
                stats.installsNew7d,
                const Key('txt_admin_installs_new_7d'),
              ),
              _statRow(
                'Nouvelles (30 jours)',
                stats.installsNew30d,
                const Key('txt_admin_installs_new_30d'),
              ),
              for (final entry in stats.installsByPlatform.entries)
                _barRow(entry.key, entry.value, maxPlatform),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.sports_esports_rounded,
                title: 'Parties',
              ),
              _statRow(
                'Total des parties',
                stats.matchesTotal,
                const Key('txt_admin_matches_total'),
              ),
              _statRow(
                'Aujourd\'hui',
                stats.matchesToday,
                const Key('txt_admin_matches_today'),
              ),
              _statRow(
                'Cette semaine',
                stats.matchesWeek,
                const Key('txt_admin_matches_week'),
              ),
              _statRow(
                'Ce mois-ci',
                stats.matchesMonth,
                const Key('txt_admin_matches_month'),
              ),
              for (final entry in stats.matchesByMode.entries)
                _barRow(entry.key, entry.value, maxMode),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.info_outline_rounded,
                title: 'Limites de lecture',
              ),
              const SizedBox(height: 8),
              const Text(
                'Un appareil 100 % hors ligne n\'est compté qu\'à sa '
                'première connexion : les installations sont enregistrées '
                'au démarrage, avec réseau. Installations ≠ comptes ≠ '
                'joueurs actifs : une installation peut exister sans '
                'compte, et un compte peut rester inactif sur la période.',
                key: Key('txt_admin_limits'),
                style: TextStyle(color: GilousColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              const Text(
                'Agrégats uniquement : aucune donnée personnelle n\'est '
                'exposée. Les parties de test (is_test = true) sont exclues.',
                style: TextStyle(color: GilousColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    return FutureBuilder<AdminDashboardStats?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const GilousLoading(message: 'Chargement des statistiques…');
        }
        final stats = snapshot.data;
        if (stats == null) {
          return GilousPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  'Statistiques indisponibles (hors ligne ou rôle '
                  'insuffisant).',
                  key: Key('txt_admin_error'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('btn_admin_retry'),
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return _buildDashboard(stats);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleAsync = ref.watch(accountRoleProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard admin')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              roleAsync.when(
                data: (role) =>
                    role.isAdmin ? _buildBody() : _buildRestricted(),
                loading: () =>
                    const GilousLoading(message: 'Vérification du rôle…'),
                error: (e, st) => _buildRestricted(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
