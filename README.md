# 法魂职业路线地图标记

给《艾尔登法环》mod **法魂（The Convergence）3.0.4.0** 用的小插件：把 27 个职业引导书里的路线和装备标在游戏的世界地图上。目前只支持**简体中文**。

*Map markers for The Convergence 3.0.4.0 (Elden Ring): the routes and items of all 27 class guides on the in-game world map, with an on/off menu at sites of grace. Simplified Chinese only. Works with version 3.0.4.0 only; marker positions may be inaccurate; a hobby project, future updates are not guaranteed.*

> **使用前请看**
> - **仅适用于法魂（The Convergence）3.0.4.0**，其他版本不能用
> - **不保证位置准确**，标记仅供参考，以游戏内实际情况为准
> - **个人兴趣制作，不保证后续更新**
>
> 与法魂团队和 FromSoftware 无关。

## 下载和安装

**[下载 ConvergenceRouteMarkers.zip](https://github.com/KouSikan929/convergence-route-markers/raw/main/download/ConvergenceRouteMarkers.zip)**

1. 先装好法魂 3.0.4.0，退出游戏
2. 把压缩包全部解压出来，放哪里都行
3. 双击 `双击安装.bat`，它会自动找到法魂，按回车开始安装
4. 照常用 `Start_Convergence.bat` 启动游戏，存档不变

卸载用 `双击卸载.bat`。法魂更新之前，先卸载。

安装程序只用 Windows 自带的功能：读取你自己的法魂文件，加上标记后放进新的 `mod-class-routes` 文件夹，再登记到法魂的两个 me3 启动配置。法魂的 `mod` 文件夹不会改动。文件和 3.0.4.0 原版对不上时会提示并停下，不会改坏东西。

## 功能

- 每个职业一种颜色：书本是引导书，圆圈数字是路线第 1～5 阶段，方块是防具，菱形是武器，彩色线段是路线，箭头指向下一站
- 捡到某职业的引导书后，才显示它的路线和物品
- 拿到的物品打上绿钩
- 赐福菜单里多一项“地图标记”（在“升级”下面），可以分别开关引导书、路线、防具、武器、已拿到的物品和每个职业，设置跟着存档保存

## 已知情况

- 图标会避开赐福，最多偏离实际位置约 120 米，以文字里的地名为准
- “满月女王套装”和“罗泽斯的斧”不会打钩
- 和别的会改地图、赐福菜单或 `regulation.bin` 的 mod 一起用时，可能只有一个生效
- 联机没有测试过

## 若要自己生成

仓库里没有游戏或法魂的文件。脚本从你自己安装的法魂里读取原文件，生成改好的版本；下载包里的 `markers.patch` 只有新增的内容。

需要：Windows、已安装的法魂 3.0.4.0、Python 3.10 以上、PowerShell 7、[SoulsFormats](https://github.com/soulsmods/SoulsFormatsNEXT)（自己编译，连同它依赖的 DLL 放进 `lib` 文件夹，清单见 `settings.ps1`）。

1. 新建 `local.ps1`，按 `settings.ps1` 里的格式写上自己的路径
2. 运行 `pwsh -File build.ps1`，它会生成文件并自动检查
3. 运行 `install.ps1` 直接装到自己的游戏（`-Remove` 卸载），或者运行 `pwsh -File package.ps1` 重新生成下载包

| 文件 | 作用 |
|---|---|
| `routes.json` | 27 个职业的路线、物品、坐标和拾取标记 |
| `gfx_icons.py` | 往地图界面文件里加图标 |
| `points.py`、`pack.ps1` | 生成地图标记和文字 |
| `menu.py`、`pack_menu.ps1` | 生成赐福菜单和开关脚本 |
| `installer/` | 给玩家用的安装程序和补丁生成器 |
| `verify.ps1`、`verify_menu.ps1`、`verify_menu.py` | 和法魂原文件对比，并模拟运行菜单和开关 |

## 致谢

下载包里的 `libzstd.dll` 来自 [Zstandard](https://github.com/facebook/zstd)（BSD 许可，见 `LICENSE-zstd.txt`）。

The Convergence 团队；SoulsFormats 和 me3 的作者。
