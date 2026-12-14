# 法魂职业路线地图标记

给《艾尔登法环》mod **法魂（The Convergence）3.0.4.0** 用的小插件：把 27 个职业引导书里的路线和装备标在游戏的世界地图上。目前只支持**简体中文**。

*Map markers for The Convergence 3.0.4.0 (Elden Ring): the routes and items of all 27 class guides on the in-game world map, with an on/off menu at sites of grace. Simplified Chinese only.*

这是爱好者自制的，与法魂团队和 FromSoftware 无关。

## 功能

- 每个职业一种颜色：书本是引导书，圆圈数字是路线第 1～5 阶段，方块是防具，菱形是武器，彩色线段是路线，箭头指向下一站
- 捡到某职业的引导书后，才显示它的路线和物品
- 拿到的物品打上绿钩
- 赐福菜单里多一项“地图标记”（在“升级”下面），可以分别开关引导书、路线、防具、武器、已拿到的物品和每个职业，设置跟着存档保存

## 已知情况

- 图标会避开赐福，最多偏离实际位置约 120 米，以文字里的地名为准
- “满月女王套装”和“罗泽斯的斧”不会打钩
- 会改 `regulation.bin`，不能和其他也改这个文件的 mod 同时生效
- 联机没有测试过
- 法魂更新后需要重新生成

## 自己生成

仓库里只有脚本和路线数据，没有游戏或法魂的文件。脚本从你自己安装的法魂里读取原文件，生成改好的版本。

需要：Windows、已安装的法魂 3.0.4.0、Python 3.10 以上、PowerShell 7、[SoulsFormats](https://github.com/soulsmods/SoulsFormatsNEXT)（自己编译，连同它依赖的 DLL 放进 `lib` 文件夹，清单见 `settings.ps1`）。

1. 新建 `local.ps1`，按 `settings.ps1` 里的格式写上自己的路径
2. 运行 `pwsh -File build.ps1`，它会生成文件并自动检查
3. 退出游戏，双击 `安装.bat`。卸载用 `卸载.bat`

安装时文件放在游戏目录的 `mod-class-routes` 文件夹里，并在法魂的两个 me3 配置里加一段，法魂的 `mod` 文件夹不会改动。`package.ps1` 可以把结果打成压缩包。

| 文件 | 作用 |
|---|---|
| `routes.json` | 27 个职业的路线、物品、坐标和拾取标记 |
| `gfx_icons.py` | 往地图界面文件里加图标 |
| `points.py`、`pack.ps1` | 生成地图标记和文字 |
| `menu.py`、`pack_menu.ps1` | 生成赐福菜单和开关脚本 |
| `verify.ps1`、`verify_menu.ps1`、`verify_menu.py` | 和法魂原文件对比，并模拟运行菜单和开关 |

## 致谢

The Convergence 团队；SoulsFormats 和 me3 的作者。
