import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _pseudoController;
  late int _selectedAvatarId;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _pseudoController = TextEditingController(text: profile.pseudo);
    _selectedAvatarId = profile.avatarId;
  }

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ResponsiveBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _pseudoController,
              maxLength: 20,
              decoration: InputDecoration(
                labelText: 'Pseudonyme',
                filled: true,
                fillColor: GilousColors.indigoCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Avatar (12 icônes locales)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: gilousAvatars.length,
                itemBuilder: (context, index) {
                  final av = gilousAvatars[index];
                  final selected = av.id == _selectedAvatarId;
                  return InkWell(
                    onTap: () => setState(() => _selectedAvatarId = av.id),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? av.color.withValues(alpha: 0.25)
                            : GilousColors.indigoCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? GilousColors.lemonAccent
                              : Colors.white.withValues(alpha: 0.12),
                          width: selected ? 2.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(av.icon, color: av.color, size: 28),
                          const SizedBox(height: 4),
                          Text(
                            av.label,
                            style: const TextStyle(fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                ref.read(profileProvider.notifier).update(
                      pseudo: _pseudoController.text,
                      avatarId: _selectedAvatarId,
                    );
                Navigator.of(context).pop();
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
