# 余光 · TRACE 17

**档案 ON–017　｜　加拿大安大略省万锦市　｜　2026 年 11 月 4 日傍晚**

**238 Helen Avenue, Markham, ON L3R 1K1, Canada**

地图与临街外观参考真实地址及公开照片。没有查到可核实的完整户型图，内部尺寸、隔墙、楼梯和陈设为游戏推定，周边街区做了简化。游戏案件和证物均为虚构，不能据此推断真实住宅情况。

邻居报警说后门的玻璃碎了，屋里没人应答。你接手勘查时，法医已移走遗体。先从客厅拱门前的木地板看起，再沿鞋印走到厨房。现场可见血迹，人物、街区和案情均属虚构。

[Godot 项目](project.godot)　·　[素材与许可](CREDITS.md)

[开场飞行实录](previews/opening.mp4)　·　[实机图集](previews/index.html)　·　[街景](previews/index.html#east)　·　[正面](previews/index.html#facade)　·　[一楼](previews/index.html#foyer)　·　[车库](previews/index.html#garage)　·　[二楼](previews/index.html#landing)　·　[地下室](previews/index.html#lower)

![Helen Avenue 238 号游戏立面](previews/frames/facade.png)

## 开始

1. 先安装 [Git LFS](https://git-lfs.com/)，再用 `git clone` 获取仓库。网页上的 Download ZIP 可能缺少两棵树的网格。用 Godot 4.8 导入 `project.godot`，等资源导入完成后按 F5。Windows 试玩版不在仓库内，本机导出后位于 `build\Trace17.exe`。使用 Forward+ 渲染。首次启动可能需要等待着色器编译。
2. 点击地球上的红点或地址。游戏会在地球画面下提前准备街区。若红点正在转动，请等候几秒，准备好后会自动起飞。摄像机旋转、下降，穿过云层，从街区上空落到警戒线前。空格或回车也可启动，飞行中再按一次即可跳过。
3. 按 W 沿步道走上台阶。看向门廊的白色双扇门，出现「推开前门」后按 E。进屋后向前穿过玄关，左转进入起居室。玄关右边的两道楼梯分别通往二楼和地下室。左边长凳旁的内门通往车库。需要关门时先向屋里多走两步，避开门扇。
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

![床头灯与窗边的散射光](previews/frames/duvet.png)

## 画面与范围

- 地球使用 NASA 日夜影像及署名云图。飞越五大湖向万锦市靠近时，镜头逐级切换五层 EOX 和安大略省的遥感影像。穿云后进入重建的街区，玩家相机从上空沿弧线下降并停在人行道上。影像都存在本地，游戏无需联网。
- 基础社区、住宅、勘查机制和扫描素材沿用作者早先的场景原型，入口和室内精细装配为本项目重新制作。可近看卧室的分层被褥、敞开抽屉及地上的衣物，客厅的胡桃木柜、书刊和音响，以及餐桌上的玻璃杯、杯内液面及织物。网格按材质合并，碰撞单独设置。
- 沙发和床褥基于作者制作的模型。靠枕、毛毯、床单和枕套使用实拍织物纹理。客厅茶几采用带 4K 材质的旧木桌，电视柜和边桌分别使用胡桃木皮和磨损木料。地毯与墙上装框画使用大都会艺术博物馆公开的馆藏影像。橱柜根据灶台、水槽和窗洞尺寸重建，搭配实拍旧木料、瓷砖和多件独立厨具。
- 前院和路边的树木使用扫描树干、树根与带透明遮罩的枝叶。中景降低网格密度，远端树线用图集。草坪按地面湿度与磨损混合拍摄的草皮、苔藓和裸土，独立草叶与落叶有弯曲和高度差。太阳光保留树影，室内补光跳过窗外植被。花坛在阴影图中用简化网格。
- 两层砖房正面设并列车库、白柱门廊和双扇门。四坡屋顶向街道开两扇老虎窗。邻居房屋共用拼板和砖墙材质。两侧车道上的 Audi A4 使用实车扫描，玻璃与车顶缺失处有修补。街边巡逻车是手工模型，Jaguar 由摄影测量辅助制作。车辆及其他素材见 [CREDITS.md](CREDITS.md)。
- 室内采用灰泥和乳胶漆表面纹理。天光由与窗洞同尺寸的矩形面光源提供，厨房灯管也是面光源，和室内灯具、动态全局光照配合。真实太阳光仍经过窗框和百叶投影。厨房与卧室增加了从窗外入射的柔和侧光。相机进入室内时会逐步调整测光、环境遮蔽和体积雾。地板与台面使用屏幕空间反射。车窗、漆面和室内玻璃使用局部反射探针。按住右键近摄时，相机会根据准星处碰撞面调整背景虚化。F2 流畅模式关闭景深、屏幕空间反射和天空反射。
- 脚步声按木地板、瓷砖、地毯、混凝土和草地分别合成，边界见 `scripts/player/footsteps.gd`。
- 一楼有玄关、起居室、餐厨区、客房、卫生间、书房和双车库。二楼有三间卧室及浴室。地下室有休闲区、洗衣和储物区。二楼室内门固定开启，车库外侧卷门固定关闭。可走动范围限于这栋住宅及其院落。其他建筑只作街景。此版专注勘查体验，未设置嫌疑人问讯、结案评分或存档。
- 默认使用原始分辨率、动态全局光照和体积雾。大窗口下若移动不流畅，按 F2 切换至降低三维分辨率的模式，再按恢复。界面分辨率不变。

## 开发与验证

- `scenes/globe_intro.tscn` 是 F5 入口，`scripts/globe/` 控制地球、标记和飞行。`scenes/neighborhood.tscn` 运行时装配住宅及玩家，街区烘焙结果可在 `scenes/birchwood.scn` 里查看。
- 街区和室内资源在地球界面后台读取，建筑、植被、灯光与反射分帧准备。`scenes/arrival.scn` 存放预先装配的静态部件，`scenes/arrival_assets.json` 列出动态加载的资源。若区域影像丢失，可在项目根目录执行 `node tools/markham.mjs` 补齐，再重新导入。
- 住宅与房门分别由 `scripts/world/hero_house.gd`、`scripts/world/helen_*.gd` 和 `scripts/interact/door.gd` 控制。现场陈设、灯光、证物位置和文字在 `scripts/world/crime_scene.gd`。相册在 `scripts/ui/field_view.gd`。
- 模型和声音已随工程提供。需要修改模型时，可用 Node.js 22 和 three 0.180.0 重建。生成器接受本地 three 包文件夹作为参数。音效使用 `node tools/render_field_audio.mjs` 生成。
- 下列回归走查要使用真实渲染器。它点击地图标记，走上台阶、打开前门、进屋并关门，往返二楼、地下室和车库，然后检查拍照、相册、手电和蹲下。最后依据玩家胶囊检查玄关至 11 个取景点的连通性，并分别移到各站位测试射线和拍照。测试图片写入 `previews/check`。加 `--skip_evidence` 或 `--view=street --evidence_only` 可把走查拆成两半同时运行。
- 本机试玩版用 Godot 4.8 的 Windows x86_64 Debug 模板导出。已在 RTX 4070 SUPER 上以 Vulkan Forward+、1600 × 900 走完开场、开关门和现场勘查，拍摄全部 11 个编号并正常退出。[开场帧耗时](build/arrival-meter.log)、[走查日志](build/site-qa.log)和[机位日志](build/frames.log)仅在本机保留。重新导出前请安装与编辑器同版本的导出模板。
- 直接运行无需重新生成资产。重做沙发、床褥或车辆时请先依照 [CREDITS.md](CREDITS.md) 获取原始 GLB，按下列文件名放在本地 `build` 内。

```powershell
godot --path . -- --walkthrough --shotdir=res://previews/check --quit=195
# 按真实时间采样到取得控制权后 3 秒。不要使用录制视频的固定帧率模式
godot --path . --resolution 1600x900 -- --meter --autoclick=1.5 --quit=105
godot --path . -- --view=porch
godot --path . -- --view=street --walkthrough --storeys_only --quit=110
godot --path . -- --view=master
godot --path . -- --view=lower
godot --path . -- --view=living
godot --headless --path . --export-debug "Windows Desktop" build/Trace17.exe
# 修改远景生成器后，重新烘焙街区
godot --path . -- --view=street --bake --quit=30
# 改动住宅静态部件或增添动态资源后，重新生成入场场景和资源清单，再导出
godot --headless --path . --script res://tools/bake_arrival.gd
godot --path . -- --view=street --inventory --quit=15
# 仅修改精细装配时才需要重新生成
npm install --prefix build/three_vendor --ignore-scripts three@0.180.0
$three = (Resolve-Path .\build\three_vendor\node_modules\three).Path
node tools/entry.mjs $three
node tools/build_interiors.mjs $three
node tools/bedroom.mjs $three .\build\bedwork\a2b2645701c94fa49e65661806219c6b.glb
node tools/sofa_fit.mjs $three .\build\sofawork\ac92f6e.glb
node tools/kitchen.mjs $three
node tools/lounge.mjs $three
# 可选的资源重建，原始数据来源见 CREDITS.md
npm install --prefix build/tree_vendor --ignore-scripts meshoptimizer@0.24.0 pngjs@7
# 车辆源文件目录应有 jaguar.glb、mk_police.glb、mk_suv.glb、tire.glb
$pngjs = (Resolve-Path .\build\tree_vendor\node_modules\pngjs).Path
node tools/vehicle_fit.mjs $three .\build\vehicle_sources $pngjs
# 巡逻车与实车扫描的原件分别为 build/patrol/crown.glb 和 test.glb
$optimizer = (Resolve-Path .\build\tree_vendor\node_modules\meshoptimizer).Path
node tools/vehicle_district.mjs $three $optimizer .\build\patrol
node tools/vehicle_district.mjs $three $optimizer .\build\patrol --check
# 原有的树木 glTF 在 assets/models，另将 fir_tree_01_1k.gltf 和 fir_tree_01.bin 放在 build/ph
node tools/field_trees.mjs --fetch-botany
node tools/field_trees.mjs
# 相同机位的游戏截图，运行后自动退出
godot --path . --resolution 1600x900 -- --view=street --lookbook=east,west,front,porch,garden,curb,police,sedan,driveway,verge,grass,oak,facade,shutters,steps,cladding,gable,utility,back,living,sofa,coffee,table,counter,bedwide,duvet --settle=2.15 --shotdir=res://previews/frames --quit=200
```

