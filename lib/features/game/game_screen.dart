import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

import 'game_controller.dart';
import 'widgets/map_board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GameController.newGame(seed: 42);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Dispatches [command] through the controller and shows a SnackBar if
  /// the engine rejected it. This is the one place button handlers funnel
  /// through, so every action gets the same feedback behavior for free.
  void _dispatch(GameCommand command) {
    final result = _controller.dispatch(command);
    if (result.isRejected && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.rejectionReason ?? 'Command rejected.')),
      );
    }
  }

  /// The first empty, allowed slot for [industryType] in [state]'s map
  /// zone, or null if no such slot exists. A minimal placeholder for slot
  /// selection until the UI grows a real "pick a slot" interaction.
  ({String cityId, String slotId})? _firstOpenSlot(
    GameState state,
    IndustryType industryType,
  ) {
    final mapZone = state.zoneById('map')!;
    for (final city in mapZone.entities) {
      for (final slot in BoardQueries.citySlots(city)) {
        if (slot.isEmpty && slot.allowedIndustries.contains(industryType)) {
          return (cityId: city.id, slotId: slot.id);
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.state;
        final currentPlayer = state.playerById(state.currentPlayerId)!;
        final era =
            state.attributes['era'] == 'canal' ? 'Canal Era' : 'Rail Era';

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
                    Text(
                        'Actions: ${state.attributes['actionsTakenThisTurn']}'),
                    const SizedBox(width: 12),
                    Text('Money: ${currentPlayer.attributes['money']}'),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: MapBoard(mapZone: state.zoneById('map')!),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: () {
                              final slot = _firstOpenSlot(
                                state,
                                IndustryType.manufacturer,
                              );
                              if (slot == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('No open manufacturer slot.'),
                                  ),
                                );
                                return;
                              }
                              _dispatch(
                                BuildIndustryCommand(
                                  playerId: state.currentPlayerId,
                                  cityId: slot.cityId,
                                  slotId: slot.slotId,
                                  industryType: IndustryType.manufacturer,
                                ),
                              );
                            },
                            child: const Text('Build'),
                          ),
                          const OutlinedButton(
                            onPressed: null,
                            child: Text('Sell'),
                          ),
                          OutlinedButton(
                            onPressed: () => _dispatch(
                              TakeLoanCommand(playerId: state.currentPlayerId),
                            ),
                            child: const Text('Loan'),
                          ),
                          const OutlinedButton(
                            onPressed: null,
                            child: Text('Scout'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
