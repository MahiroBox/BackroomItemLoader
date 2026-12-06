# Backroom Item Loader Development Guide

English | [简体中文](DEV.md)

This guide explains how to build custom item mods for *Escape the Backrooms* with Backroom Item Loader. For installation, see the [README](README.en.md).

## 1. Preparation

Create a regular UE4SS BP mod containing a `ModActor` and a `DataAsset`.

For help, join the *Escape the Backrooms* [modding community](https://discord.gg/xtxmytc7PZ).

## 2. Registering Items

In `ModActor`, create an array of `ST_Item` structs named `ItemRegistry`. Add one element per new item and fill in:

| Field | Description |
| --- | --- |
| `Name`, `Description` | Item name and description. **Click the dropdown arrow (▼) next to the property and set "Localization" to "No"**, otherwise the text may not display correctly |
| `Rarity`, `Icon`, `ArmVisibility`, `bUseInterpolation` | Basic properties |
| `ItemClass` | An Actor inheriting from `/Game/NewInventorySystem/Items/BP_Item.BP_Item`. Set the mesh; you may also override the `Use Item` event for custom use logic |
| `DroppedItemClass` | An Actor inheriting from `/Game/NewInventorySystem/DroppedItems/BP_DroppedItem.BP_DroppedItem`; just set the mesh |
| `AnimIdle`, `AnimEquip` | You can use assets from `/Game/Player/Anims` directly |

> **Note**: Other events, functions and variable defaults of the parent class can be overridden, but the default value of `ID` is automatically overwritten by the loader with its assigned ID.

## 3. Mod Files

The final mod folder should contain at least these four assets:

- `ModActor`
- `DA_MyItem`
- `BP_MyItem`
- `BP_DroppedItem_MyItem`

## 4. Example Project

[**BackroomCustomItemMod**](https://github.com/MahiroBox/BackroomCustomItemMod)

## 5. Packaging and Loading

1. After packaging, rename the pak file following the BPMod workflow.
2. Put the pak into the `LogicMods` folder.
3. Launch the game and read the `DataTable` to see the newly added items.
