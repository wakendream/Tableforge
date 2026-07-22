import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter/foundation.dart';
import 'package:game_core/game_core.dart';

/// Thin adapter between the Flutter UI and the generic `game_core` engine.
///
/// The UI never calls `GameEngine.apply` directly — it calls [dispatch]
/// with a [GameCommand]. This is the one place that knows how to route a
/// command through the engine, publish the resulting [state], and report
/// rejections, so every action widget (build, sell, loan, scout, ...) can
/// share the same plumbing instead of re-implementing it.
class GameController extends ChangeNotifier {
  GameController({required BirminghamGame game})
      : _engine = game.engine,
        _state = game.state;

  factory GameController.newGame({required int seed}) {
    return GameController(game: BirminghamGame.newGame(seed: seed));
  }

  final GameEngine _engine;
  GameState _state;

  /// The current, live game state. Widgets should read from this (not from
  /// a snapshot taken at construction time) so they rebuild on every change.
  GameState get state => _state;

  /// The most recent rejection reason, if the last dispatched command was
  /// rejected. Cleared to null on the next successfully applied command.
  String? get lastRejectionReason => _lastRejectionReason;
  String? _lastRejectionReason;

  /// Routes [command] through the engine, updates [state], and notifies
  /// listeners regardless of whether the command was applied or rejected.
  /// Returns the [CommandResult] so callers can react immediately (e.g.
  /// show a SnackBar) without waiting for a rebuild.
  CommandResult dispatch(GameCommand command) {
    final result = _engine.apply(_state, command);
    _state = result.state;
    _lastRejectionReason = result.isRejected ? result.rejectionReason : null;
    notifyListeners();
    return result;
  }
}
