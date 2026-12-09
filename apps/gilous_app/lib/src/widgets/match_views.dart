import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../theme/gilous_theme.dart';
import 'countdown_badge.dart';
import 'letter_tile.dart';

class MatchScoreHeader extends StatelessWidget {
  const MatchScoreHeader({
    super.key,
    required this.snapshot,
    required this.title,
    this.remaining,
  });

  final MatchSnapshot snapshot;
  final String title;
  final Duration? remaining;

  @override
  Widget build(BuildContext context) {
    final p1 = snapshot.players[0];
    final p2 = snapshot.players[1];
    final s1 = snapshot.totalScores[p1.id] ?? 0;
    final s2 = snapshot.totalScores[p2.id] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: GilousColors.lemonAccent,
                      ),
                ),
                if (remaining != null) CountdownBadge(remaining: remaining!),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                _PlayerScoreChip(player: p1, score: s1),
                const Text(
                  'VS',
                  style: TextStyle(
                    color: GilousColors.textMuted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                _PlayerScoreChip(player: p2, score: s2),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerScoreChip extends StatelessWidget {
  const _PlayerScoreChip({required this.player, required this.score});

  final Player player;
  final int score;

  @override
  Widget build(BuildContext context) {
    final av = avatarById(player.avatarId);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(av.icon, size: 18, color: av.color),
        const SizedBox(width: 6),
        Text(
          '${player.pseudo}: ',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(
          '$score',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: GilousColors.lemonAccent,
          ),
        ),
      ],
    );
  }
}

/// Vue interactive de saisie d'un mot a partir de 9 tuiles tactiles (Section 5).
class TactileWordSearchView extends StatefulWidget {
  const TactileWordSearchView({
    super.key,
    required this.letters,
    required this.activePlayer,
    required this.remaining,
    required this.vibrationsEnabled,
    required this.onSubmit,
    this.onTileTap,
    this.isBot = false,
    this.subtitle = 'Mot adverse masqué jusqu\'à la fin de la manche',
  });

  final List<String> letters;
  final Player activePlayer;
  final Duration remaining;
  final bool vibrationsEnabled;
  final ValueChanged<String> onSubmit;
  final VoidCallback? onTileTap;
  final String subtitle;
  final bool isBot;

  @override
  State<TactileWordSearchView> createState() => _TactileWordSearchViewState();
}

class _TactileWordSearchViewState extends State<TactileWordSearchView> {
  late List<int> _displayOrder;
  final List<int> _selectedSourceIndices = <int>[];

  @override
  void initState() {
    super.initState();
    _displayOrder = List<int>.generate(widget.letters.length, (i) => i);
  }

  @override
  void didUpdateWidget(covariant TactileWordSearchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePlayer.id != widget.activePlayer.id ||
        oldWidget.letters.join() != widget.letters.join()) {
      _displayOrder = List<int>.generate(widget.letters.length, (i) => i);
      _selectedSourceIndices.clear();
    }
  }

  String get _currentWord =>
      _selectedSourceIndices.map((idx) => widget.letters[idx]).join();

  void _tapPoolTile(int sourceIndex) {
    if (_selectedSourceIndices.contains(sourceIndex)) return;
    if (widget.vibrationsEnabled) HapticFeedback.selectionClick();
    widget.onTileTap?.call();
    setState(() => _selectedSourceIndices.add(sourceIndex));
  }

  void _removeWordSlot(int slotIndex) {
    if (widget.vibrationsEnabled) HapticFeedback.selectionClick();
    widget.onTileTap?.call();
    setState(() => _selectedSourceIndices.removeAt(slotIndex));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'À vous, ${widget.activePlayer.pseudo}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isBot
                            ? 'Le bot réfléchit à son mot...'
                            : widget.subtitle,
                        style: const TextStyle(
                          color: GilousColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                CountdownBadge(remaining: widget.remaining),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Zone du mot compose
        Container(
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: GilousColors.indigoCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: GilousColors.lemonAccent.withValues(alpha: 0.45)),
          ),
          child: IgnorePointer(
            ignoring: widget.isBot,
            child: _selectedSourceIndices.isEmpty
                ? const Center(
                    child: Text(
                      'Touchez les tuiles ci-dessous pour composer votre mot',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GilousColors.textMuted),
                    ),
                  )
                : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: List<Widget>.generate(
                    _selectedSourceIndices.length,
                    (slot) {
                      final idx = _selectedSourceIndices[slot];
                      return LetterTile(
                        letter: widget.letters[idx],
                        size: 42,
                        highlight: true,
                        onTap: () => _removeWordSlot(slot),
                      );
                    },
                  ),
                ),
        ),
        ),
        const SizedBox(height: 18),
        // 9 tuiles tactiles disponibles
        IgnorePointer(
          ignoring: widget.isBot,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: _displayOrder.map((srcIdx) {
            final used = _selectedSourceIndices.contains(srcIdx);
            return LetterTile(
              letter: widget.letters[srcIdx],
              size: 50,
              used: used,
              onTap: () => _tapPoolTile(srcIdx),
            );
          }).toList(),
        ),
        ),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _selectedSourceIndices.isEmpty
                    ? null
                    : () => setState(() => _selectedSourceIndices.clear()),
                icon: const Icon(Icons.backspace_outlined),
                label: const Text('Effacer'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _displayOrder.shuffle()),
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Mélanger'),
              ),
            ),
          ],
        ),
        const Spacer(),
        ElevatedButton.icon(
          key: const Key('btn_submit_word'),
          onPressed: widget.isBot || _selectedSourceIndices.isEmpty
              ? null
              : () => widget.onSubmit(_currentWord),
          icon: const Icon(Icons.check_rounded),
          label: Text(
            _currentWord.isEmpty
                ? 'Passer (0 pt)'
                : 'Valider « $_currentWord »',
          ),
        ),
      ],
    );
  }
}
