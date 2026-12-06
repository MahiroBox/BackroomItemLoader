# Backroom Item Loader 开发指南

[English](DEV.en.md) | 简体中文

本文说明如何基于 Backroom Item Loader 为 *Escape the Backrooms* 制作自定义物品模组。安装方法见 [README](README.md)。

## 1. 准备

创建常规的 UE4SS BP 模组，包含 `ModActor` 与 `DataAsset`。

如需指引，可加入 *Escape the Backrooms* 的[模组社区](https://discord.gg/xtxmytc7PZ)。

## 2. 注册物品

在 `ModActor` 中新建名为 `ItemRegistry` 的 `ST_Item` 结构数组，为每个新物品添加一个元素并填写：

| 字段                                                           | 说明                                                                                                                       |
| -------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `Name`、`Description`                                      | 物品名称与描述。**需点击属性旁的倒三角（▼），将"本地化"（Localization）设置为"否"**，否则文本可能无法正常显示       |
| `Rarity`、`Icon`、`ArmVisibility`、`bUseInterpolation` | 基础属性                                                                                                                   |
| `ItemClass`                                                  | 继承自 `/Game/NewInventorySystem/Items/BP_Item.BP_Item` 的 Actor。设置网格体；也可重写 `Use Item` 事件来自定义使用逻辑 |
| `DroppedItemClass`                                           | 继承自 `/Game/NewInventorySystem/DroppedItems/BP_DroppedItem.BP_DroppedItem` 的 Actor，设置网格体即可                    |
| `AnimIdle`、`AnimEquip`                                    | 可直接使用 `/Game/Player/Anims` 目录下的资产                                                                             |

> **注意**：父类的其他事件、函数及变量默认值均可重写，但 `ID` 的默认值会被加载器自动覆盖为其分配的 ID。

## 3. 模组文件

最终 MOD 文件夹最少应包含以下四个资产：

- `ModActor`
- `DA_MyItem`
- `BP_MyItem`
- `BP_DroppedItem_MyItem`

## 4. 示例项目

[**BackroomCustomItemMod**](https://github.com/MahiroBox/BackroomCustomItemMod)

## 5. 打包与加载

1. 打包后，按 BPMod 流程重命名 pak 文件。
2. 将 pak 放入 `LogicMods` 文件夹。
3. 进入游戏读取 `DataTable`，即可看到新添加的物品。
