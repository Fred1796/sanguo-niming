# 三国：逆命

> **天命劫**：一款以东汉末年为舞台的神话三国肉鸽构筑卡牌游戏 MVP。

选择曹操或刘备，从残城起兵；在三十次三选一抉择中收复十八城、构筑军势、招募将魂，最终挑战黄天三阶段 Boss。

![曹操、刘备与领袖牌美术预览](docs/card-art-previews/leaders.png)

## 核心体验

- **三十次抉择**：每轮固定提供推进、经营、机遇三种节点，在扩张、资源与风险之间取舍。
- **十八城版图**：从初始城向相邻黄巾城池推进，城市收入会持续塑造本局经济。
- **站场战斗**：三前军、两后援与一阵法位；军令、蓄势、战势、城防和敌方意图共同决定每回合。
- **构筑与将魂**：收集军团、计策、阵法、领袖牌与唯一将魂；将魂阵亡后进入战殁区，不再循环。
- **神鬼觉醒**：第二阶段后抉择领袖神鬼觉醒，并可培养夏侯惇、关羽的天命将魂变体。
- **黄天之乱**：面对普通到天命品质的攻城战，以及波才、张宝、张角三场阶段 Boss 战。

![军团与计策卡牌美术预览](docs/card-art-previews/corps.png)

## 当前 MVP 内容

- 可玩领袖：曹操、刘备。
- 完整跑局：30 次选择、18 座城池、5 种节点品质、3 个阶段 Boss 与结局判定。
- 可收集内容：完整 v1 卡池、10 位原版魏蜀将魂、4 种将魂觉醒、12 件装备、10 条国策。
- 可用操作：鼠标点击、拖拽出牌、拖拽攻击、卡牌详情与局外卡牌图鉴。
- 本地单槽自动存档；离开地图、商店、招募、奖励与 Boss 准备界面后可继续。

数值与内容仍处于 MVP 平衡阶段，尚未进入发行、联网或最终美术打磨阶段。

## 快速开始

### 环境

- [Godot 4.6.3](https://godotengine.org/)
- Git

### 运行

1. 克隆仓库。
2. 在 Godot 项目管理器中导入根目录的 `project.godot`。
3. 打开项目并按 `F5` 运行主场景；从标题界面选择领袖开始新局。

也可以在命令行中验证项目可被 Godot 导入：

```bash
GODOT_BIN=/path/to/Godot
"$GODOT_BIN" --headless --path . --editor --quit
```

## 测试

先将 `GODOT_BIN` 指向本机 Godot 可执行文件，再运行完整无头测试集：

```bash
GODOT_BIN=/path/to/Godot
for test_file in tests/*_test.gd; do
  "$GODOT_BIN" --headless --path . -s "res://$test_file" || exit 1
done
```

常用的针对性检查：

```bash
"$GODOT_BIN" --headless --path . -s res://tests/battle_test.gd
"$GODOT_BIN" --headless --path . -s res://tests/full_card_pool_test.gd
"$GODOT_BIN" --headless --path . -s res://tests/ui_smoke_test.gd
```

## 项目结构

| 路径 | 用途 |
| --- | --- |
| `data/` | 领袖、卡牌、将魂、城市、敌人、Boss、装备、国策与节点 JSON 数据。 |
| `game/` | Godot 场景、战斗状态、跑局状态、地图、UI 与存档逻辑。 |
| `assets/` | 卡牌、敌人、领袖与界面美术资源。 |
| `tests/` | 无头规则测试与 1280×720 UI 烟雾测试。 |
| `docs/` | MVP 规范、内容表、环境说明、美术清单与设计记录。 |

## 设计与开发资料

- [MVP 主规范](docs/mvp-spec-v1.0.md)：第一版的权威产品、规则与验收基线。
- [卡牌与将魂总表](docs/card-catalog-v0.1.md)：卡牌、将魂与天命变体的规范文本。
- [敌人与 Boss 表](docs/enemy-boss-table-v0.1.md)：敌军、阵法、法术与 Boss 机制。
- [奖励与经济表](docs/reward-economy-table-v0.1.md)：节点奖励、商店、招募和经济规则。
- [本地环境说明](docs/setup.md)：更细的启动与单项测试命令。

## 美术说明

当前 MVP 美术采用统一的“暗金神话战争”方向。卡牌与敌方资源由 AI 辅助生成后人工筛选、命名与接入；生成范围与验收记录见 [卡牌美术清单](docs/card-art-generation-manifest.md) 和 [敌方美术清单](docs/enemy-art-generation-manifest.md)。
