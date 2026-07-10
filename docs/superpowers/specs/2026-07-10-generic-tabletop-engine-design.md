# 通用桌游引擎架构设计

日期：2026-07-10

## 背景

Tableforge 的长期目标不是只实现一套《工业城市伯明翰》风格规则，而是先建立一套可复用的回合制桌游模拟引擎，然后在其上实现具体游戏规则。当前 `packages/game_core` 已经具备纯 Dart 包、`GameState`、`GameCommand`、`GameEvent`、`GameEngine.apply` 和最小建造动作，但这些模型直接包含城市、行业槽位、产业类型等伯明翰专属概念，泛化能力不足。

本设计将 `game_core` 重新定位为通用桌游引擎框架。伯明翰规则迁移到独立规则包中，依赖并配置 `game_core`，而不是污染框架层。

## 目标

- 将 `game_core` 改造成不含任何具体游戏概念的通用回合制桌游引擎。
- 支持通过命令、规则、事件、reducer 推进游戏状态。
- 支持事件流回放，便于存档、调试、测试和未来局域网同步。
- 让伯明翰规则作为独立包实现，复用同一套引擎接口。
- 为 CLI 和 Flutter UI 提供同一套外部适配接口：读取状态、提交命令、展示事件。

## 非目标

本阶段不实现完整伯明翰规则，不实现完整 Mautoma，不实现 Flutter UI 交互，也不实现局域网联机。本阶段重点是重新定义引擎边界和扩展机制。

## 包结构

```text
packages/
  game_core/              通用桌游引擎框架
  brass_birmingham/       伯明翰规则实现，依赖 game_core
  game_core_cli/          可选的通用 CLI 调试壳，依赖 game_core
```

`game_core` 不知道城市、行业、煤铁、啤酒、Mautoma、运河时代或铁路时代。所有这些概念都属于 `brass_birmingham`。

## game_core 核心模型

### GameState

`GameState` 是通用状态容器，包含玩家、区域、全局属性、事件流和基础推进字段。

```dart
class GameState {
  const GameState({
    required this.seed,
    required this.turnNumber,
    required this.currentPlayerId,
    required this.players,
    required this.zones,
    required this.attributes,
    required this.events,
    required this.nextEventSequence,
    required this.isEnded,
  });

  final int seed;
  final int turnNumber;
  final String currentPlayerId;
  final List<PlayerState> players;
  final Map<String, Zone> zones;
  final Map<String, Object?> attributes;
  final List<GameEvent> events;
  final int nextEventSequence;
  final bool isEnded;
}
```

`attributes` 用来保存具体游戏的全局状态。例如伯明翰可以存放 `era`、`actionCount`、`deckState` 等字段。框架只保存和传递这些字段，不解释含义。

### PlayerState

玩家模型只包含通用身份字段和自定义属性。

```dart
class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.kind,
    required this.attributes,
  });

  final String id;
  final String name;
  final String kind;
  final Map<String, Object?> attributes;
}
```

`kind` 是字符串，如 `human`、`automa`、`remote`。框架不对它做语义判断。伯明翰包可以在 `attributes` 中保存金钱、收入、分数、手牌、玩家板等信息。

### Zone 与 ZoneEntity

`Zone` 是通用区域容器，用来承载地图、牌堆、市场、玩家区域或任意共享区域。

```dart
class Zone {
  const Zone({
    required this.id,
    required this.entities,
    required this.attributes,
  });

  final String id;
  final List<ZoneEntity> entities;
  final Map<String, Object?> attributes;
}

class ZoneEntity {
  const ZoneEntity({
    required this.id,
    required this.attributes,
  });

  final String id;
  final Map<String, Object?> attributes;
}
```

伯明翰包可以用 `Zone(id: 'map')` 保存城市实体，用 `Zone(id: 'market')` 保存资源市场，用 `Zone(id: 'discard')` 保存弃牌。框架不会知道这些区域里是什么。

### GameCommand

命令是玩家或系统试图做的动作。命令可能合法，也可能非法。

```dart
abstract class GameCommand {
  String get type;
  String get playerId;
  Map<String, Object?> get payload;
}
```

框架按 `type` 路由命令。具体游戏包可以提供类型安全的命令类，例如 `BuildIndustryCommand`，但它们仍然实现通用 `GameCommand` 接口。

### GameEvent

事件是规则确认后实际发生的事实。状态应由事件应用得到，事件应可记录、可回放、可用于 UI 日志和未来同步。

```dart
abstract class GameEvent {
  int get sequence;
  String get type;
  Map<String, Object?> get payload;
}
```

事件不是普通文本日志。UI 可以把事件渲染成人类可读内容，但事件本身必须保持结构化。

## 规则和引擎

### Rule

规则负责校验命令并把合法命令解析成事件。

```dart
abstract class Rule<C extends GameCommand> {
  String get commandType;
  RuleResult validate(GameState state, C command);
  List<GameEvent> resolve(GameState state, C command);
}
```

`validate` 只判断合法性，不改状态。`resolve` 只产出事件，不直接改状态。

### EventReducer

Reducer 负责把事件应用到状态，得到下一状态。

```dart
abstract class EventReducer {
  bool canApply(GameEvent event);
  GameState apply(GameState state, GameEvent event);
}
```

如果某个事件没有 reducer，这是规则包配置错误，应在测试或开发阶段暴露，而不是作为普通非法输入吞掉。

### GameEngine

`GameEngine` 负责把命令、规则、事件、reducer、回合推进和结束条件串起来。

```dart
class GameEngine {
  GameEngine({
    required List<Rule> rules,
    required List<EventReducer> reducers,
    required TurnStructure turnStructure,
    required List<EndCondition> endConditions,
  });

  CommandResult apply(GameState state, GameCommand command) {
    // 1. 按 command.type 查找 Rule。
    // 2. validate 失败时返回 rejected 和 CommandRejectedEvent。
    // 3. validate 成功后 resolve 事件。
    // 4. reducer 顺序应用事件得到新状态。
    // 5. 检查回合推进和结束条件。
    // 6. 返回 CommandResult。
  }
}
```

`GameEngine` 不包含任何具体游戏规则。新增游戏时，新增规则包并注册 rules、reducers、turnStructure、endConditions。

## 回合推进和结束条件

框架提供通用接口，具体游戏实现细节。

```dart
abstract class TurnStructure {
  String nextPlayerId(GameState state);
  bool isTurnComplete(GameState state);
}

abstract class EndCondition {
  bool isGameEnded(GameState state);
}
```

伯明翰包可以在 `TurnStructure` 中实现两行动制、玩家顺序、时代切换入口等逻辑。时代结算本身不作为框架特殊分支，而是普通命令和事件链。例如伯明翰可以定义 `AdvanceEraCommand`，由伯明翰规则产出结算事件。

## CommandResult 与非法输入

`CommandResult` 继续作为外层调用 `GameEngine.apply` 的返回值。

```dart
class CommandResult {
  const CommandResult({
    required this.status,
    required this.state,
    required this.events,
    this.rejectionReason,
  });

  final CommandResultStatus status;
  final GameState state;
  final List<GameEvent> events;
  final String? rejectionReason;
}
```

运行期非法输入，例如未知玩家、未知命令、目标不存在、资源不足，都应返回 `rejected`，并生成结构化 `CommandRejectedEvent`。开发期配置错误，例如某事件没有 reducer，可以抛出异常并由测试暴露。

## 回放能力

框架提供 `Replayer`，用初始状态和事件流重建状态。

```dart
class Replayer {
  GameState replay(
    GameState initialState,
    List<GameEvent> events, {
    required List<EventReducer> reducers,
  });
}
```

存档可以保存初始设置、随机种子、命令流、事件流和可选快照。事件流是调试和联网同步的核心事实来源。

## 查询接口

UI、CLI 和 Mautoma 都不应复制规则。具体游戏包需要提供查询层。

```dart
abstract class RuleSet {
  List<String> availableCommandTypes(GameState state, String playerId);
  RuleResult checkLegality(GameState state, GameCommand command);
}
```

后续可以在具体游戏包中扩展更细的查询，例如某个目标为什么不可选、某个动作会消耗哪些资源、确认后会产生哪些主要事件。

## brass_birmingham 包

伯明翰包负责所有具体游戏内容。

```text
packages/brass_birmingham/
  lib/
    commands/    BuildIndustryCommand, SellGoodsCommand, BuildLinkCommand, ...
    events/      IndustryBuiltEvent, GoodsSoldEvent, LinkBuiltEvent, ...
    rules/       BuildIndustryRule, SellGoodsRule, BuildLinkRule, ...
    reducers/    IndustryBuiltReducer, GoodsSoldReducer, LinkBuiltReducer, ...
    setup/       BirminghamGame.newGame(seed)
    data/        城市、连接、行业板块、卡牌、商人、Mautoma 牌等静态数据
    queries/     BirminghamQueries
```

`BirminghamGame.newGame(seed)` 是伯明翰游戏的组装入口，返回配置好的 `GameEngine` 和初始 `GameState`。Flutter UI、CLI 或测试通过这个入口开始一局。

## CLI 定位

CLI 不是核心架构，只是引擎的外层操控台。它用于在 Flutter UI 完成前手动输入动作、观察事件和状态。

CLI 不包含规则，不直接修改状态。它只做三件事：

1. 展示当前状态摘要。
2. 把用户输入交给具体游戏的命令解析器转换为 `GameCommand`。
3. 调用 `GameEngine.apply` 并打印事件或非法原因。

文本命令解析器属于具体游戏包，因为只有具体游戏知道命令格式。

## 测试策略

### game_core 测试

`game_core` 的测试不得引用任何伯明翰概念。应使用一个极小的假游戏规则集验证框架行为，例如数字计数游戏：命令让计数器加一，事件记录加一，reducer 更新状态，结束条件在计数达到阈值时触发。

需要覆盖：

- 未知命令返回 rejected。
- 非法命令返回 rejected 和 `CommandRejectedEvent`。
- 合法命令产出事件并通过 reducer 更新状态。
- 事件序号递增。
- 缺失 reducer 作为配置错误暴露。
- `Replayer` 能从事件流重建相同状态。
- 回合推进和结束条件按接口生效。

### brass_birmingham 测试

伯明翰包测试具体规则：建造、卖货、铺路、贷款、侦查、发展、时代结算、Mautoma 解析和计分。测试应尽量使用规则书场景和回放用例。

### 集成测试

用 `BirminghamGame.newGame(seed)` 跑一个短命令序列，验证具体规则包和通用框架能正确协作。

## 迁移计划

当前 `game_core` 中的伯明翰专属模型需要迁出。

1. 在 `game_core` 中建立通用模型、规则接口、reducer、回放器和测试假游戏。
2. 新建 `packages/brass_birmingham`，把现有城市、行业槽位、产业类型、种子地图和建造规则迁入。
3. 让现有 Flutter 壳通过 `brass_birmingham` 的入口创建游戏，而不是直接使用 `game_core` 的伯明翰专属类型。
4. 在伯明翰包内继续补充卖货、铺路、贷款、侦查、发展和 Mautoma。
5. 需要 CLI 时，先做薄操控台，不在 CLI 中写规则。

## 成功标准

本阶段完成后应满足：

- `game_core` 中没有伯明翰专属类型名、事件名或规则名。
- `game_core` 测试使用假游戏证明框架可泛化。
- 伯明翰规则在独立包中运行，通过 `GameEngine.apply` 推进状态。
- 命令、事件、reducer、回放的边界清晰。
- 外层 UI/CLI 只依赖引擎入口和具体游戏适配器，不直接改状态。
