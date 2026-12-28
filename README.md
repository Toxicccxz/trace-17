# 余光 · TRACE 17

**档案 OH–017　｜　美国俄亥俄州，枫谷镇　｜　2026 年 11 月 4 日傍晚**

邻居报警说后门的玻璃碎了，屋里没人应答。你接手勘查时，法医已移走遗体。先从客厅拱门前的木地板看起，再沿鞋印走到厨房。现场可见血迹，人物、街区和案情均属虚构。

[Godot 项目](project.godot)　·　[素材与许可](CREDITS.md)

[对比本次更新前后的 14 个实机机位](previews/light/index.html)　·　[街边树木与轿车](previews/light/after/east.png)　·　[卧室窗光](previews/light/after/bed.png)　·　[餐厅](previews/light/after/table.png)

![从警戒线外望向 1427 号住宅](previews/light/after/front.png)

## 开始

1. 先安装 [Git LFS](https://git-lfs.com/)，再用 `git clone` 获取仓库。网页上的 Download ZIP 可能缺少两棵树的网格。用 Godot 4.8 导入 `project.godot`，等资源导入完成后按 F5。Windows 试玩版约 1.2 GB，不在仓库内，本机导出后位于 `build\Trace17.exe`。使用 Forward+ 渲染。首次启动可能需要等待着色器编译。
2. 点击地球上的红点或地址。摄像机旋转、下降，穿过云层，从街区上空落到警戒线前。空格或回车也可启动，飞行中再按一次即可跳过。
3. 按 W 沿步道走上台阶。看向红门，出现「推开前门」后按 E。进屋向左看就是客厅。需要关门时先向屋里多走两步，避开门扇。
4. 接近黄色编号牌，对准后按 E 拍照。同一编号可以重拍。按 Tab 回看照片和笔记。11 处记录全部拍摄后，仍可自由勘查。照片只保存在本次运行的内存中。

| 操作 | 按键 |
| --- | --- |
| 走动、环视 | WASD 或方向键、鼠标 |
| 快走、蹲下 | 按住 Shift、按住 C 或 Ctrl |
| 开关门、拍摄编号牌 | E 或左键 |
| 近距离观察 | 按住右键，用滚轮调节焦距 |
| 手电、隐藏界面 | F、H |
| 查看现场相册 | Tab 打开或返回，左右键或单击缩略图切换照片 |
| 操作提示、流畅模式、全屏 | F1、F2、F11 |
| 释放鼠标 | Esc，单击画面继续 |
| 退出 | Alt + F4 或关闭窗口 |

## 现场实机画面

| [地球与案件标记](previews/01-map.png) | [社区上空](previews/03-aerial.png) | [前门](previews/06-door.png) |
| --- | --- | --- |
| [开门](previews/07-entrance.png) | [玄关](previews/09-foyer.png) | [客厅](previews/08-living.png) |
| [厨房](previews/14-kitchen.png) | [卧室](previews/15-bedroom.png) | [手机特写](previews/17-macro.png) |

![从玄关看向客厅和厨房](previews/08-living.png)

## 画面与范围

- 地球使用 NASA 日夜影像及署名云图。近地农田、房屋和路网由程序生成。两段三维镜头在云层中衔接，最后使用玩家相机直接接管视角。无需地图服务或网络。
- 本机原有的 `crime-scene-demo` 提供基础社区、住宅、勘查机制和扫描素材。参照 `no-ararat` 的 Pump Deep / Ultra 做法，重新制作入口和室内精细装配。可近看卧室的分层被褥、敞开抽屉及地上的衣物，客厅的胡桃木柜、书刊和音响，以及餐桌上的玻璃杯、杯内液面及织物。网格按材质合并，碰撞单独设置。
- 近景保留树木的树干、细枝与带透明遮罩的叶片。为适应实时渲染，部分枝叶经过精简，远端街区沿用单面树木影像。草坪混合草皮、露土和独立植株，落叶来自实拍图集。轿车使用摄影测量辅助制作的模型。两款 SUV 使用手工车身和重采样的扫描轮胎。车辆及其他素材的详细来源见 [CREDITS.md](CREDITS.md)。
- 室内采用灰泥和乳胶漆表面纹理。天光由与窗洞同尺寸的矩形面光源提供，厨房灯管也是面光源，和室内灯具、动态全局光照配合。真实太阳光仍经过窗框和百叶投影。地板与台面使用屏幕空间反射。车窗、漆面和室内玻璃使用局部反射探针。按住右键近摄时，相机会根据准星处碰撞面调整背景虚化。F2 流畅模式关闭景深、屏幕空间反射和天空反射。
- 脚步声按木地板、瓷砖、地毯、混凝土和草地分别合成，边界见 `scripts/player/footsteps.gd`。
- 更早的实机对比仍保留在项目里：[扫描素材](previews/scans/index.html)、[室内装配](previews/realism/index.html)。
- 屋内包括玄关、客厅、厨房餐厅、走廊、卧室、卫生间和书房。可走动范围限于这栋住宅及其院落。其他建筑只作街景。此版专注勘查体验，未设置嫌疑人问讯、结案评分或存档。
- 默认使用原始分辨率、动态全局光照和体积雾。大窗口下若移动不流畅，按 F2 切换至降低三维分辨率的模式，再按恢复。界面分辨率不变。

## 开发与验证

- `scenes/globe_intro.tscn` 是 F5 入口，`scripts/globe/` 控制地球、标记和飞行。`scenes/neighborhood.tscn` 运行时装配住宅及玩家，街区烘焙结果可在 `scenes/birchwood.scn` 里查看。
- 住宅与房门分别由 `scripts/world/hero_house.gd` 和 `scripts/interact/door.gd` 控制。现场陈设、灯光、证物位置和文字在 `scripts/world/crime_scene.gd`。相册在 `scripts/ui/field_view.gd`。
- 模型和声音已随工程提供。需要修改模型时，可用 Node.js 22 和 three 0.180.0 重建。生成器接受本地 three 包文件夹作为参数。音效使用 `node tools/render_field_audio.mjs` 生成。
- 下列回归走查要使用真实渲染器。它点击地图标记，走上台阶、打开前门、进屋并关门，然后检查拍照、相册、手电和蹲下。最后依据玩家胶囊检查玄关至 11 个取景点的连通性，并分别移到各站位测试射线和拍照。测试图片写入 `previews/check`。加 `--skip_evidence` 或 `--view=street --evidence_only` 可把走查拆成两半同时运行。
- 本机导出的 Windows 试玩版采用 Godot 4.7.2 的 Debug 模板，已通过整段自动走查并正常退出。同版本 Release 模板曾在关闭游戏时崩溃，原因尚未确认。重新导出时请选 Debug。预设使用本机的 Windows x86-64 模板，换电脑后可清空自定义模板路径并安装对应的默认导出模板。

```powershell
godot --path . -- --walkthrough --shotdir=res://previews/check --quit=110
godot --path . -- --view=porch
godot --path . -- --view=living
godot --headless --path . --export-debug "Windows Desktop" build/Trace17.exe
# 修改远景生成器后，重新烘焙街区
godot --path . -- --view=street --bake --quit=30
# 仅修改精细装配时才需要重新生成
node tools/entry.mjs C:\Projects\Godot\no-ararat\three-pump\node_modules\three
$three = "C:\Projects\Godot\no-ararat\three-pump\node_modules\three"
node tools/build_interiors.mjs $three
node tools/bedroom.mjs $three
node tools/kitchen.mjs $three
node tools/lounge.mjs $three
# 可选的资源重建，原始数据来源见 CREDITS.md
npm install --prefix build/tree_vendor --ignore-scripts meshoptimizer@0.24.0 pngjs@7
# 车辆源文件目录应有 jaguar.glb、mk_police.glb、mk_suv.glb、tire.glb
$pngjs = (Resolve-Path .\build\tree_vendor\node_modules\pngjs).Path
node tools/vehicle_fit.mjs $three .\build\vehicle_sources $pngjs
# 原有的树木 glTF 在 assets/models，另将 fir_tree_01_1k.gltf 和 fir_tree_01.bin 放在 build/ph
node tools/field_trees.mjs
# 相同机位的游戏截图，运行后自动退出
godot --path . -- --view=street --lookbook=west,east,table,bedwide,living,front --shotdir=res://previews/local --quit=100
```

