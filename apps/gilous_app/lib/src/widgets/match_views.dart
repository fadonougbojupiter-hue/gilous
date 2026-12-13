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

class _TileDragData {
  const _TileDragData({
    required this.sourceIndex,
    required this.fromWord,
  });

  final int sourceIndex;
  final bool fromWord;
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

  void _feedbackNotify() {
    if (widget.vibrationsEnabled) HapticFeedback.selectionClick();
    widget.onTileTap?.call();
  }

  void _tapPoolTile(int sourceIndex) {
    if (_selectedSourceIndices.contains(sourceIndex)) return;
    _feedbackNotify();
    setState(() => _selectedSourceIndices.add(sourceIndex));
  }

  void _removeWordSlot(int slotIndex) {
    _feedbackNotify();
    setState(() => _selectedSourceIndices.removeAt(slotIndex));
  }

  void _handleDropOnWordZone(_TileDragData data) {
    if (widget.isBot) return;
    _feedbackNotify();
    setState(() {
      if (data.fromWord) {
        _selectedSourceIndices.remove(data.sourceIndex);
        _selectedSourceIndices.add(data.sourceIndex);
      } else if (!_selectedSourceIndices.contains(data.sourceIndex)) {
        _selectedSourceIndices.add(data.sourceIndex);
      }
    });
  }

  void _handleDropOnWordSlot(_TileDragData data, int targetSlot) {
    if (widget.isBot) return;
    _feedbackNotify();
    setState(() {
      if (data.fromWord) {
        final fromSlot = _selectedSourceIndices.indexOf(data.sourceIndex);
        if (fromSlot == -1) return;
        _selectedSourceIndices.removeAt(fromSlot);
        final insertAt = targetSlot.clamp(0, _selectedSourceIndices.length);
        _selectedSourceIndices.insert(insertAt, data.sourceIndex);
      } else if (!_selectedSourceIndices.contains(data.sourceIndex)) {
        final insertAt = targetSlot.clamp(0, _selectedSourceIndices.length);
        _selectedSourceIndices.insert(insertAt, data.sourceIndex);
      }
    });
  }

  void _handleDropOnPoolZone(_TileDragData data) {
    if (widget.isBot || !data.fromWord) return;
    _feedbackNotify();
    setState(() => _selectedSourceIndices.remove(data.sourceIndex));
  }

  void _handleDropOnPoolSlot(_TileDragData data, int targetPoolSlot) {
    if (widget.isBot) return;
    _feedbackNotify();
    setState(() {
      if (data.fromWord) {
        _selectedSourceIndices.remove(data.sourceIndex);
      }
      _displayOrder.remove(data.sourceIndex);
      final insertAt = targetPoolSlot.clamp(0, _displayOrder.length);
      _displayOrder.insert(insertAt, data.sourceIndex);
    });
  }

  Widget _buildDraggableSlot({
    required int sourceIndex,
    required bool fromWord,
    required double size,
    required bool highlight,
    required bool used,
    required Key tileKey,
    required bool Function(_TileDragData data) canAccept,
    required void Function(_TileDragData data) onAccept,
    VoidCallback? onTap,
  }) {
    final letter = widget.letters[sourceIndex];
    final canDrag = !widget.isBot && (fromWord || !used);
    return DragTarget<_TileDragData>(
      onWillAcceptWithDetails: (details) =>
          !widget.isBot && canAccept(details.data),
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidateData, rejectedData) {
        final hovered = candidateData.isNotEmpty;
        final tile = LetterTile(
          key: tileKey,
          letter: letter,
          size: size,
          highlight: highlight,
          used: used,
          onTap: onTap,
        );
        return AnimatedScale(
          scale: hovered ? 1.08 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Draggable<_TileDragData>(
            key: ValueKey<String>('drag_${fromWord ? 'word' : 'pool'}_$sourceIndex'),
            data: _TileDragData(
              sourceIndex: sourceIndex,
              fromWord: fromWord,
            ),
            maxSimultaneousDrags: canDrag ? 1 : 0,
            feedback: Material(
              color: Colors.transparent,
              child: Transform.scale(
                scale: 1.08,
                child: LetterTile(
                  letter: letter,
                  size: size,
                  highlight: highlight,
                ),
              ),
            ),
            childWhenDragging: Opacity(
              opacity: 0.25,
              child: LetterTile(
                letter: letter,
                size: size,
                highlight: highlight,
                used: used,
              ),
            ),
            child: tile,
          ),
        );
      },
    );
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
        // Zone du mot compose (depot et reordonnancement par glisser-deposer)
        DragTarget<_TileDragData>(
          key: const Key('word_zone'),
          onWillAcceptWithDetails: (details) => !widget.isBot,
          onAcceptWithDetails: (details) => _handleDropOnWordZone(details.data),
          builder: (context, candidateData, rejectedData) {
            final isHovered = candidateData.isNotEmpty;
            return Container(
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: GilousColors.indigoCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isHovered
                      ? GilousColors.lemonAccent
                      : GilousColors.lemonAccent.withValues(alpha: 0.45),
                  width: isHovered ? 2.0 : 1.0,
                ),
              ),
              child: IgnorePointer(
                ignoring: widget.isBot,
                child: _selectedSourceIndices.isEmpty
                    ? const Center(
                        child: Text(
                          'Touchez ou glissez les tuiles ici pour composer votre mot',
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
                            return _buildDraggableSlot(
                              sourceIndex: idx,
                              fromWord: true,
                              size: 42,
                              highlight: true,
                              used: false,
                              tileKey: Key('word_tile_$idx'),
                              canAccept: (data) => data.sourceIndex != idx,
                              onAccept: (data) =>
                                  _handleDropOnWordSlot(data, slot),
                              onTap: () => _removeWordSlot(slot),
                            );
                          },
                        ),
                      ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        // 9 tuiles tactiles disponibles (glisser-deposer libre dans la rangee ou vers le mot)
        DragTarget<_TileDragData>(
          key: const Key('pool_zone'),
          onWillAcceptWithDetails: (details) =>
              !widget.isBot && details.data.fromWord,
          onAcceptWithDetails: (details) => _handleDropOnPoolZone(details.data),
          builder: (context, candidateData, rejectedData) {
            final isReturning = candidateData.any((d) => d != null && d.fromWord);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isReturning
                      ? GilousColors.lemonAccent.withValues(alpha: 0.75)
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: IgnorePointer(
                ignoring: widget.isBot,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List<Widget>.generate(
                    _displayOrder.length,
                    (poolIdx) {
                      final srcIdx = _displayOrder[poolIdx];
                      final used = _selectedSourceIndices.contains(srcIdx);
                      return _buildDraggableSlot(
                        sourceIndex: srcIdx,
                        fromWord: false,
                        size: 50,
                        highlight: false,
                        used: used,
                        tileKey: Key('pool_tile_$srcIdx'),
                        canAccept: (data) =>
                            data.fromWord || data.sourceIndex != srcIdx,
                        onAccept: (data) =>
                            _handleDropOnPoolSlot(data, poolIdx),
                        onTap: () => _tapPoolTile(srcIdx),
                      );
                    },
                  ),
                ),
              ),
            );
          },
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

/// Vue d'une epreuve de departage v2 (§2/§2 bis, Phase 13) : compteur
/// « Epreuve n° N », chronometre, 9 lettres (fondu anime a chaque nouvelle
/// epreuve), tentatives du joueur courant avec verdict immediat, saisie
/// libre (tentatives multiples sans penalite) et abandon confirme.
class TiebreakTrialView extends StatefulWidget {
  const TiebreakTrialView({
    super.key,
    required this.trial,
    required this.remaining,
    required this.myAttempts,
    required this.onSubmit,
    required this.onAbandon,
    this.feedback,
    this.playerSelector,
    this.previousSolutions = const <String>[],
  });

  final TiebreakTrial trial;
  final Duration remaining;
  final List<TiebreakAttempt> myAttempts;
  final String? feedback;
  final Widget? playerSelector;
  final List<String> previousSolutions;
  final void Function(String word) onSubmit;
  final VoidCallback onAbandon;

  @override
  State<TiebreakTrialView> createState() => _TiebreakTrialViewState();
}

class _TiebreakTrialViewState extends State<TiebreakTrialView> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirmAbandon() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abandonner le match ?'),
        content: const Text(
          'Si vous abandonnez, vous perdez le departage donc le match.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Continuer'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Abandonner'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) widget.onAbandon();
  }

  @override
  Widget build(BuildContext context) {
    final trial = widget.trial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Epreuve n° ${trial.number}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: GilousColors.lemonAccent,
                      ),
                ),
                CountdownBadge(remaining: widget.remaining),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Wrap(
            key: ValueKey<int>(trial.number),
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: trial.letters
                .map((l) => LetterTile(letter: l, size: 46))
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          trial.duration.inSeconds <= 30
              ? 'Épreuve 3 : trouvez le mot le plus long en ${trial.duration.inSeconds} s. La solution de 9 lettres sera dévoilée à la fin.'
              : 'Retrouvez le mot de 9 lettres mélangé : le premier qui le trouve gagne l\'épreuve.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: GilousColors.textMuted),
        ),
        if (widget.previousSolutions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: widget.previousSolutions
                .map((s) => Chip(label: Text('Solution — $s')))
                .toList(),
          ),
        ],
        if (widget.playerSelector != null) ...<Widget>[
          const SizedBox(height: 14),
          widget.playerSelector!,
        ],
        if (widget.myAttempts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: widget.myAttempts.map((a) {
              return Chip(
                label: Text(
                  '${a.rawWord.toUpperCase()} ${a.valid ? '✓' : '✗'}',
                  style: TextStyle(
                    color: a.valid
                        ? GilousColors.lemonAccent
                        : GilousColors.textMuted,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: 'Votre mot',
            filled: true,
            fillColor: GilousColors.indigoCard,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onSubmitted: (value) {
            widget.onSubmit(value);
            _controller.clear();
          },
        ),
        if (widget.feedback != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            widget.feedback!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GilousColors.lemonAccent),
          ),
        ],
        const Spacer(),
        ElevatedButton(
          onPressed: () {
            widget.onSubmit(_controller.text);
            _controller.clear();
          },
          child: const Text('Valider'),
        ),
        TextButton(
          onPressed: _confirmAbandon,
          child: const Text('Abandonner'),
        ),
      ],
    );
  }
}
