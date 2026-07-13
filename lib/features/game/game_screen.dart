import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'widgets/map_board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameState _state;

  @override
  void initState() {
    super.initState();
    _state = BirminghamGame.newGame(seed: 42).state;
  }

  @override
  Widget build(BuildContext context) {
    final currentPlayer = _state.playerById(_state.currentPlayerId)!;
    final era = _state.attributes['era'] == 'canal' ? 'Canal Era' : 'Rail Era';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableforge'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                era,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    currentPlayer.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text('Money: ${currentPlayer.attributes['money']}'),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MapBoard(mapZone: _state.zoneById('map')!),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actions',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(onPressed: null, child: Text('Build')),
                      OutlinedButton(onPressed: null, child: Text('Sell')),
                      OutlinedButton(onPressed: null, child: Text('Loan')),
                      OutlinedButton(onPressed: null, child: Text('Scout')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
