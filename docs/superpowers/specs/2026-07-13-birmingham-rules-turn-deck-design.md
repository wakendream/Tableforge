# 伯明翰规则覆盖、回合系统与牌堆设计

日期：2026-07-13

## 背景

`game_core`（通用引擎）与 `brass_birmingham`（伯明翰规则包）的架构重构已经完成并合并到 `main`。当前 `brass_birmingham` 只实现了一个动作——建造（`BuildIndustryCommand`）。`TurnStructure` 接口存在但从未被 `GameEngine` 调用，`currentPlayerId` 从游戏开始就固定不变，任何玩家可以在任意时刻建造。牌堆、随机抽卡完全没有建模。Mautoma 只是一个字符串占位字段。

本设计推进伯明翰规则覆盖的下一批内容：卖货、铺路、贷款、侦查、发展，加上驱动这些动作所需的回合系统和牌堆机制，并为 Mautoma 决策留出可替换接口。所有动作都通过 `GameEngine.apply` 以 API 方式直接调用和验证，不依赖 UI。

## 目标

- 实现回合系统：引擎在每次成功应用命令后自动检查行动数，行动数用完自动切换到下一玩家，不需要额外的 `EndTurnCommand`。
- 为 `TurnStructure` 增加 `advanceTurn` 方法，让具体游戏决定如何重置自己的行动计数，`game_core` 不需要知道 `actionsTakenThisTurn` 这个字段名。
- 在 `brass_birmingham` 中实现贷款（Take Loan）、侦查（Scout）、发展（Develop）、铺路（Build Link）、卖货（Sell Goods）五个动作，每个都是完整的 Command/Event/Rule/Reducer 四件套。
- 建立牌堆机制：抽牌堆和弃牌堆作为 `Zone`，手牌作为玩家属性，抽牌/弃牌是普通命令-事件-reducer 链路，用种子保证可重现。本阶段只做机制验证，卡面数据（具体城市卡/产业卡内容）后续再补。
- 为 Mautoma 建立 `MautomaPolicy` 决策接口，并提供一个最小可用实现，用于验证"AI 也能通过 `GameEngine.apply` 驱动"，不追求策略质量。
- 所有新增动作、回合推进、牌堆操作都必须有 API 级测试（直接调用 `engine.apply`），不依赖任何 UI 交互来验证逻辑正确性。

## 非目标

- 不实现完整的商人/市场卖货规则细节（价格表、市场格子数量等）——先用最小合法的卖货条件跑通链路。
- 不录入完整的伯明翰城市卡/产业卡牌面数据——只建立牌堆/抽牌/弃牌机制，用最小示例卡集合验证。
- 不实现完整时代结算（Canal → Rail 的收尾计分、翻转城市卡等）——本阶段只到"行动和回合能正确推进"为止，时代切换作为后续阶段。
- 不实现 Mautoma 的真实决策策略（选牌、选建造目标等游戏智能）——只搭建接口和一个占位策略。
- 不实现 UI 按钮交互——按钮接线是独立的后续工作，不在本设计范围内。
- 不实现最终计分（victory points 结算）。

## TurnStructure 扩展

现有接口：

```dart
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
}
```

扩展为：

```dart
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
  GameState advanceTurn(GameState state);
}
```

`advanceTurn` 由具体游戏实现，负责返回"切换到下一玩家、重置行动计数"之后的完整状态。`game_core` 不解释 `advanceTurn` 内部做了什么。

## GameEngine 变更

`GameEngine.apply` 在事件全部应用完、结束条件检查之前，插入回合推进检查：

```dart
CommandResult apply(GameState state, GameCommand command) {
  final rule = _rulesByType[command.type];
  if (rule == null) {
    return _reject(state, 'Unknown command type: ${command.type}');
  }

  final legality = rule.validate(state, command);
  if (!legality.isLegal) {
    return _reject(state, legality.reason!);
  }

  final events = rule.resolve(state, command);
  var nextState = state;
  for (final event in events) {
    nextState = _applyEvent(nextState, event);
  }

  if (turnStructure.isTurnComplete(nextState)) {
    nextState = turnStructure.advanceTurn(nextState);
  }

  nextState = _checkEndConditions(nextState);

  return CommandResult(
    status: CommandResultStatus.applied,
    state: nextState,
    events: events,
  );
}
```

非法命令（`_reject` 分支）不触发回合推进检查——只有成功应用的命令才计入行动。

## BirminghamTurnStructure 实现

```dart
class BirminghamTurnStructure implements TurnStructure {
  static const _actionsPerTurn = 2;

  @override
  bool isTurnComplete(GameState state) {
    final actionsTaken = state.attributes['actionsTakenThisTurn'] as int? ?? 0;
    return actionsTaken >= _actionsPerTurn;
  }

  @override
  String nextPlayerId(GameState state) {
    final currentIndex = state.players.indexWhere(
      (p) => p.id == state.currentPlayerId,
    );
    final nextIndex = (currentIndex + 1) % state.players.length;
    return state.players[nextIndex].id;
  }

  @override
  GameState advanceTurn(GameState state) {
    return state.copyWith(
      currentPlayerId: nextPlayerId(state),
      turnNumber: state.turnNumber + 1,
      attributes: {...state.attributes, 'actionsTakenThisTurn': 0},
    );
  }
}
```

`actionsTakenThisTurn` 的递增责任落在每个动作的 reducer 上（见下）。

## 行动计数递增约定

每个新增动作的 reducer，在返回新状态前，都要把 `attributes['actionsTakenThisTurn']` 加一：

```dart
GameState apply(GameState state, SomeEvent event) {
  final actionsTaken = state.attributes['actionsTakenThisTurn'] as int? ?? 0;
  return state.copyWith(
    // ...动作自身的状态变更...
    attributes: {...state.attributes, 'actionsTakenThisTurn': actionsTaken + 1},
  );
}
```

已有的 `IndustryBuiltReducer` 需要同步补上这一行,否则建造这个已实现动作不会计入行动数,导致回合永远不会推进。

`BirminghamGame.newGame` 的初始 `attributes` 需要加上 `'actionsTakenThisTurn': 0`。

## 玩家状态字段扩展

当前 `PlayerState.attributes` 里已有 `money`/`income`/`score`。新增动作需要的字段：

- `hand`: `List<Map<String, Object?>>` —— 玩家手牌，元素是卡片的属性 map(见下方牌堆章节的卡片 schema)。
- 其余字段(如已建产业清单)可以通过查询 `map` Zone 上的槎位反推,不需要在玩家属性上重复记录。

`BirminghamGame.newGame` 初始化时给每个玩家 `hand: []`(本阶段开局不强制发起始手牌,由测试自行通过 `DrawCardsCommand` 验证抽牌链路)。

## 牌堆机制

### Zone 建模

```text
Zone(id: 'drawDeck')     — 抽牌堆,entities 是卡片(ZoneEntity),越靠 list 末尾越先抽到
Zone(id: 'discardPile')  — 弃牌堆,entities 是已弃卡片
```

卡片作为 `ZoneEntity`,属性 schema:

```text
ZoneEntity.id: 卡片唯一 id,如 'card-001'
ZoneEntity.attributes:
  'kind': 'city' | 'industry' | 'wild'
  'cityId': String?   (kind == 'city' 时使用,对应 map Zone 上的城市 id)
  'industryTypes': List<IndustryType>?  (kind == 'industry' 时使用)
```

本阶段的最小示例卡集合:8 张卡(3 张对应现有 3 个城市的 city 卡,4 张 industry 卡覆盖已有的 industryType,1 张 wild),不追求还原完整伯明翰牌库数量。

### 洗牌与种子

`BirminghamGame.newGame(seed: ...)` 用 `Random(seed)` 对初始 8 张卡洗牌后放入 `drawDeck`。相同 seed 产生相同初始牌序,不同 seed 产生不同牌序 —— 用测试验证这一点。

### DrawCardsCommand / DiscardCardsCommand

```dart
class DrawCardsCommand implements GameCommand {
  const DrawCardsCommand({required this.playerId, required this.count});
  final String playerId;
  final int count;
}

class DiscardCardsCommand implements GameCommand {
  const DiscardCardsCommand({required this.playerId, required this.cardIds});
  final String playerId;
  final List<String> cardIds;
}
```

`DrawCardsRule.validate`:
- `drawDeck` 剩余数量 >= `count`,否则 illegal(`'Draw deck only has N cards, cannot draw M.'`)。

`DrawCardsRule.resolve` 产出 `CardsDrawnEvent(playerId, cardIds)`。

`CardsDrawnReducer.apply`:从 `drawDeck` 移除对应卡片,加入该玩家 `attributes['hand']`。**抽牌不计入 `actionsTakenThisTurn`**——抽牌是回合开始的自动/半自动动作,不是伯明翰规则里的"行动",本阶段先不递增计数,后续做真实回合结构时再决定是否要单独建模"回合开始阶段"。

`DiscardCardsRule.validate`:
- 每个 `cardId` 都存在于该玩家 `hand` 中,否则 illegal。

`DiscardCardsRule.resolve` 产出 `CardsDiscardedEvent(playerId, cardIds)`。

`CardsDiscardedReducer.apply`:从玩家 `hand` 移除,加入 `discardPile`。弃牌本身也不计入 `actionsTakenThisTurn`(弃牌通常是其他动作——比如侦查——的一部分,由那个动作的 reducer 负责计数,不是独立行动)。

## 新增动作:贷款(Take Loan)

```dart
class TakeLoanCommand implements GameCommand {
  const TakeLoanCommand({required this.playerId});
  final String playerId;
}
```

`TakeLoanRule.validate`:
- 玩家存在,否则 illegal。
- 无其他前置条件(伯明翰规则允许随时贷款,不检查已贷款次数上限——本阶段从简)。

`TakeLoanRule.resolve` 产出 `LoanTakenEvent(playerId)`。

`LoanTakenReducer.apply`:
- 玩家 `money` += 30。
- 玩家 `income` -= 3(收入不低于最低档,本阶段允许降到 0,不做下溢保护之外的边界处理——若 income - 3 < 0 则设为 0)。
- `actionsTakenThisTurn` += 1。

## 新增动作:侦查(Scout)

```dart
class ScoutCommand implements GameCommand {
  const ScoutCommand({
    required this.playerId,
    required this.discardCardIds,
  });
  final String playerId;
  final List<String> discardCardIds;
}
```

`ScoutRule.validate`:
- `discardCardIds.length == 2`(伯明翰规则:弃两张手牌才能侦查),否则 illegal(`'Scout requires discarding exactly 2 cards.'`)。
- 每张 `discardCardIds` 都存在于玩家 `hand`,否则 illegal(`'Card $id is not in hand.'`)。

`ScoutRule.resolve` 产出 `ScoutedEvent(playerId, discardCardIds)`。

`ScoutedReducer.apply`:
- 从玩家 `hand` 移除 `discardCardIds` 对应卡片,加入 `discardPile`。
- 玩家 `hand` 加入一张 `kind: 'wild'` 卡(本阶段简化:直接构造一张新 wild 卡对象,不从牌堆抽取,因为最小示例卡集合里 wild 卡数量有限,若牌堆里还有 wild 卡则优先从牌堆取,若没有则退化为直接生成——测试覆盖两种路径)。
- `actionsTakenThisTurn` += 1。

## 新增动作:发展(Develop)

```dart
class DevelopCommand implements GameCommand {
  const DevelopCommand({
    required this.playerId,
    required this.cityId,
    required this.slotId,
  });
  final String playerId;
  final String cityId;
  final String slotId;
}
```

发展在真实规则里是"移除自己已建产业格上的最低等级产业方块,不获得任何直接收益,为后续更高等级产业腾位置"。本阶段简化为:

`DevelopRule.validate`:
- 城市/槎位存在,否则 illegal。
- 槎位当前被该玩家占用(`occupyingPlayerId == command.playerId`),否则 illegal(`'Slot $slotId is not occupied by player $playerId.'`)。

`DevelopRule.resolve` 产出 `SlotDevelopedEvent(playerId, cityId, slotId)`。

`SlotDevelopedReducer.apply`:
- 把该槎位的 `occupyingPlayerId`/`industryType` 清空(退回未占用状态,模拟"移除产业方块")。
- `actionsTakenThisTurn` += 1。

## 新增动作:铺路(Build Link)

```dart
class BuildLinkCommand implements GameCommand {
  const BuildLinkCommand({required this.playerId, required this.linkId});
  final String playerId;
  final String linkId;
}
```

链接数据已经存在于 `map` Zone 的 `attributes['links']`(`id`/`fromCityId`/`toCityId`),但目前没有"是否已建"和"归属玩家"字段。本设计扩展每条 link 的 map 结构,加入:
- `'builtByPlayerId'`: `String?`,初始为 `null`。

`BuildLinkRule.validate`:
- `linkId` 存在于 `map.attributes['links']`,否则 illegal(`'Link $linkId does not exist.'`)。
- 该 link 的 `builtByPlayerId == null`,否则 illegal(`'Link $linkId is already built.'`)。

`BuildLinkRule.resolve` 产出 `LinkBuiltEvent(playerId, linkId)`。

`LinkBuiltReducer.apply`:
- 更新 `map.attributes['links']` 中对应 link 的 `builtByPlayerId` 为 `command.playerId`(通过重建 links 列表实现,`Zone`/`ZoneEntity` 都是不可变值对象)。
- `actionsTakenThisTurn` += 1。

`BoardQueries` 新增 `linkOwner(Zone mapZone, String linkId)` 查询方法,供后续 UI/测试读取归属,不直接暴露 `attributes` 结构给调用方。

## 新增动作:卖货(Sell Goods)

真实规则的卖货依赖商人位置、资源连通性等复杂条件。本阶段最小化为:

```dart
class SellGoodsCommand implements GameCommand {
  const SellGoodsCommand({
    required this.playerId,
    required this.cityId,
    required this.slotId,
  });
  final String playerId;
  final String cityId;
  final String slotId;
}
```

`SellGoodsRule.validate`:
- 城市/槎位存在,否则 illegal。
- 槎位被该玩家占用且 `industryType` 是可售类型(`manufacturer`/`cottonMill`/`pottery`——本阶段定义为"消费品类"产业),否则 illegal(`'Slot $slotId has no sellable goods.'`)。

`SellGoodsRule.resolve` 产出 `GoodsSoldEvent(playerId, cityId, slotId)`。

`GoodsSoldReducer.apply`:
- 玩家 `score` += 该产业类型对应的固定分值(本阶段用简单映射:`manufacturer: 3, cottonMill: 2, pottery: 2`,不是真实规则表,仅用于验证链路)。
- 槎位标记为"已售出"(新增槎位属性 `'sold': bool`,初始 `false`,卖出后设为 `true`;`BuildIndustryRule` 建造新产业时重置为 `false`)。
- `actionsTakenThisTurn` += 1。

## MautomaPolicy 接口

```dart
abstract class MautomaPolicy {
  GameCommand? chooseCommand(GameState state);
}
```

返回 `null` 表示当前无合法动作可选(引擎侧不处理这个信号,调用方——测试或后续的 automa 驱动循环——决定如何应对,比如跳过或结束回合)。

本阶段提供一个最小实现,只用于验证链路可用,不追求决策质量:

```dart
class FirstLegalMautomaPolicy implements MautomaPolicy {
  const FirstLegalMautomaPolicy();

  @override
  GameCommand? chooseCommand(GameState state) {
    // 依次尝试:对第一个空槎位建造第一个允许的产业类型;
    // 找不到任何空槎位则返回 null。
  }
}
```

测试验证:当 `currentPlayerId == 'automa'` 时,调用 `policy.chooseCommand(state)` 得到的命令能被 `engine.apply` 成功应用。`MautomaPolicy` 不是 `GameEngine` 的一部分,是 `brass_birmingham` 提供、由调用方(测试/未来的游戏循环)显式驱动的独立组件。

## BirminghamGame.newGame 变更

```dart
static BirminghamGame newGame({required int seed}) {
  final engine = GameEngine(
    rules: [
      BuildIndustryRule(),
      TakeLoanRule(),
      ScoutRule(),
      DevelopRule(),
      BuildLinkRule(),
      SellGoodsRule(),
      DrawCardsRule(),
      DiscardCardsRule(),
    ],
    reducers: [
      IndustryBuiltReducer(),
      LoanTakenReducer(),
      ScoutedReducer(),
      SlotDevelopedReducer(),
      LinkBuiltReducer(),
      GoodsSoldReducer(),
      CardsDrawnReducer(),
      CardsDiscardedReducer(),
    ],
    turnStructure: BirminghamTurnStructure(),
    endConditions: const [],
  );

  final state = GameState(
    seed: seed,
    turnNumber: 1,
    currentPlayerId: 'human',
    players: [
      PlayerState(
        id: 'human',
        name: 'Human Player',
        kind: 'human',
        attributes: {'money': 17, 'income': 10, 'score': 0, 'hand': []},
      ),
      PlayerState(
        id: 'automa',
        name: 'Mautoma',
        kind: 'automa',
        attributes: {'money': 0, 'income': 0, 'score': 0, 'hand': []},
      ),
    ],
    zones: {
      'map': BoardData.seedMapZone(),
      'drawDeck': BoardData.seedDrawDeckZone(seed: seed),
      'discardPile': const Zone(id: 'discardPile', entities: [], attributes: {}),
    },
    attributes: const {'era': 'canal', 'actionsTakenThisTurn': 0},
    events: const [],
    nextEventSequence: 1,
    isEnded: false,
  );

  return BirminghamGame(engine: engine, state: state);
}
```

## 测试策略

所有测试直接调用 `engine.apply(state, command)`,不经过 UI:

- **回合推进测试**(`turn_structure_test.dart` 扩展或新增 `birmingham_turn_test.dart`):连续对同一玩家应用 2 个合法动作,断言第 2 次应用后 `currentPlayerId` 切换、`actionsTakenThisTurn` 归零、`turnNumber` +1。断言非法命令不推进行动计数。
- **每个新动作**独立测试文件,覆盖:1 个成功路径 + 至少 2 个非法输入路径(参照已有 `build_industry_test.dart` 的模式)。
- **牌堆测试**(`deck_test.dart`):同 seed 初始 `drawDeck` 顺序一致;`DrawCardsCommand` 从 deck 移到 hand;`DiscardCardsCommand` 从 hand 移到 discardPile;抽超过剩余数量返回 rejected。
- **Mautoma 测试**(`mautoma_policy_test.dart`):`FirstLegalMautomaPolicy` 在有空槎位时返回合法命令且可被 `engine.apply` 接受;无空槎位时返回 `null`。
- **集成测试**(扩展 `new_game_test.dart` 或新增 `game_loop_test.dart`):跑一串跨越至少一次回合切换的命令序列(如 human 建造两次→自动切到 automa→automa 贷款一次+侦查一次→自动切回 human),断言最终 `currentPlayerId`、双方 `money`/`score`/`hand` 状态符合预期。

## 成功标准

- `TurnStructure.advanceTurn` 落地,`GameEngine.apply` 在行动数用完后自动切换玩家,无需额外命令。
- 贷款、侦查、发展、铺路、卖货、抽牌、弃牌均有完整 Command/Event/Rule/Reducer 四件套和 API 级测试。
- 相同 seed 下牌堆初始顺序可重现,不同 seed 产生不同顺序。
- `MautomaPolicy` 接口存在,`FirstLegalMautomaPolicy` 能驱动 automa 玩家做出至少一个合法动作。
- 所有新增/修改代码通过 `dart test`/`dart analyze`,不引入新的分析器警告。
- 全程不依赖 Flutter UI 做任何逻辑验证——每个动作都可以脱离 UI 通过直接调用 `engine.apply` 完成验证。
