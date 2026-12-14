# ShiroSync · 末班来电

**横版动作角色扮演游戏　·　Godot 4.7　·　v1.3.0**

旧七号站停运三年了。今晚，站台上的公用电话却打进了第七分部。电话那头的年轻人只说了一句，想让母亲给他留一碗面。

![律在雨夜接起红色听筒的游戏标题画面](.github/preview/title.png)

扮演值夜班的律，穿过中横街，在夜宵摊和旧件铺寻找线索，再与分部同伴潜入旧站。找回散落的三段录音，决定这通电话的结局。

| 中横街 · 余姨的夜宵摊 | 黑市 · 队友支援 |
| :---: | :---: |
| ![雨夜的摊位与街坊](.github/preview/street.png) | ![律与悠协同战斗](.github/preview/combat.png) |

## 运行

1. 克隆仓库，或下载 [v1.3.0 源码](https://github.com/WangDC142/ShiroSync-ARPG/archive/refs/tags/v1.3.0.zip) 后解压。
2. 使用 **Godot 4.7 stable 标准版** 导入仓库根目录的 [project.godot](project.godot)，等待资源首次导入完成。
3. 按 **F5** 运行。选「开始游戏」进入剧情，也可以直接打开「天台训练 → 天台连战」试手。训练使用独立物资和成绩。

## 操作

| 场合 | 按键 |
| --- | --- |
| 街区探索 | WASD 移动，Shift 快跑，F 交互，C 扫描 |
| 调查 | M 地图，L 档案，I 背包 |
| 跳跃与冲刺 | 轻点空格小跳，按住高跳。Shift 冲刺，空中可再冲刺一次 |
| 近战 | 按住 J 连击，W＋J 上挑，空中 J 追击，S＋J 下坠 |
| 反制与支援 | K 脉冲反制，Q 队友支援，E 同步合击 |
| 动作演示 | F1 后按 D 进入进阶页，F 暂停或播放，拖动进度条查看动作 |

## 工程

主场景是 [afterrain/episode.tscn](afterrain/episode.tscn)。当前章节的逻辑、美术、音频和测试集中在 [afterrain](afterrain/)。旧序章与原型保留在工程中，部分资源仍由当前章节使用。

- [工程目录与完整操作说明](工程目录说明.md)
- [1.3 界面、角色与战斗更新](afterrain/notes/1.3更新与验收.md)
- [测试与 Windows 导出](afterrain/notes/测试与导出.md)
- [美术、字体、音乐与第三方许可](afterrain/notes/素材与许可.md)
