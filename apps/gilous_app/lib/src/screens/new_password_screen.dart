import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';

/// Definition du nouveau mot de passe apres un lien de reinitialisation
/// (evenement `passwordRecovery` ou retour Web `type=recovery`).
/// Confirmation obligatoire ; ne touche jamais au compte, a l'XP, au
/// niveau, aux themes, aux trophees ou aux statistiques.
class SetNewPasswordScreen extends ConsumerStatefulWidget {
  const SetNewPasswordScreen({super.key});

  @override
  ConsumerState<SetNewPasswordScreen> createState() =>
      _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends ConsumerState<SetNewPasswordScreen> {
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _busy = false;
  bool _done = false;
  String? _message;

  @override
  void dispose() {
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    setState(() => _message = message);
  }

  Future<void> _submit() async {
    final password = _newController.text;
    final confirmation = _confirmController.text;
    if (password.length < 6) {
      _showMessage('Mot de passe trop faible (6 caractères minimum).');
      return;
    }
    if (password != confirmation) {
      _showMessage('Les deux mots de passe ne correspondent pas.');
      return;
    }
    setState(() => _busy = true);
    final result = await ref.read(authServiceProvider).updatePassword(password);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = result.ok;
      _message = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau mot de passe')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GilousPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'Choisissez un nouveau mot de passe pour votre '
                      'compte. Votre progression, votre XP, vos thèmes '
                      'et vos statistiques ne changent pas.',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('txt_new_password'),
                      controller: _newController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nouveau mot de passe',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('txt_confirm_password'),
                      controller: _confirmController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirmer le mot de passe',
                      ),
                    ),
                    const SizedBox(height: 16),
                    GilousPrimaryButton(
                      key: const Key('btn_set_new_password'),
                      label: 'Valider le nouveau mot de passe',
                      icon: Icons.lock_rounded,
                      onPressed: _busy ? null : _submit,
                    ),
                    if (_done) ...<Widget>[
                      const SizedBox(height: 8),
                      GilousSecondaryButton(
                        key: const Key('btn_new_password_continue'),
                        label: 'Continuer',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ],
                ),
              ),
              if (_message != null) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _message!,
                  key: const Key('txt_new_password_message'),
                  style: const TextStyle(color: GilousColors.goldLight),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
