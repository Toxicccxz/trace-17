# 余光 · TRACE 17

**档案 ON–017　｜　加拿大安大略省万锦市　｜　2010 年 11 月 8 日夜间**

**238 Helen Avenue, Markham, ON L3R 1K1, Canada**

默认进入住宅复原模式。地下室影音区参考同一场景的彩色和黑白照片，一楼客餐厅参考公开的黑白照片。一楼电视间根据庭审报道中的对坐关系和座位视线布置。尚未找到 238 号的同期平面图，仅参考同街 218 号和 262 号房源的房间尺度。隔墙、家具尺寸、灯光和照片外的空间均有推定。复原综合了不同时间的描述。

[车库过道](previews/period.html#carentry)　·　[侧巷](previews/period.html#alley)　·　[后院](previews/period.html#baygarden)　·　[厨房后门](previews/period.html#glassway)

[二楼走廊](previews/period.html#passage)　·　[主卧](previews/period.html#master)　·　[前侧卧室](previews/period.html#upstairs)　·　[后侧卧室](previews/period.html#rear)　·　[临街书房](previews/period.html#office)

[地下室影音区](previews/period.html#screening)　·　[一楼客餐厅](previews/period.html#parlour)　·　[电视间](previews/period.html#family)　·　[沙发上的视角](previews/period.html#doorway)　·　[逐项来源与推定范围](CREDITS.md#2010-年住宅复原依据)

本机可用浏览器打开 [实机图集](previews/period.html)，在「住宅布置图」中点击房间或家具切换机位。每张图都附有参照材料和推定说明。图中的布置按游戏场景绘制。

在地球界面按 **F3** 可切换到傍晚的虚构勘查模式。该模式保留原本的 11 处证物及相册玩法，故事和物证与真实案件无关。

[Godot 项目](project.godot)　·　[素材与许可](CREDITS.md)

[虚构模式开场实录](previews/opening.mp4)　·　[傍晚图集](previews/index.html)　·　[街景](previews/index.html#east)　·　[正面](previews/index.html#facade)　·　[一楼](previews/index.html#foyer)　·　[车库](previews/index.html#garage)　·　[二楼](previews/index.html#landing)　·　[地下室](previews/index.html#lower)

## 车库、侧巷与后院

在一楼楼梯旁打开通往车库过道的门，转身下三级木阶。正面带两处黄铜五金的白门通向停车区。两侧的白门和车库卷门固定不动。

从街上面朝住宅，沿车库左侧的石板路走到后院。走过砖地，登上两级弧形台阶，拉开玻璃门就能进入厨房。门可以从两侧操作。对准门按 **E** 或左键，按 **F** 切换手电。拍照后按 **Tab** 可查看拍摄位置的资料说明。

[《明报》刊出的三张住宅照片](https://info.51.ca/articles/333035)可对照过道的门和栏杆、侧巷的落水管和铺路板、后墙的门窗及露台桌椅。照片没有记录案发当晚的准确照明。游戏采用后门壁灯、窗内透光、街灯余光和偏冷的天空光。巷道长度、门后连接、植被和暗部物品均有推定。夜景省略了后来勘查时放置的标牌及标带。

图集中打开车库过道、侧巷或后院的首张图，点击「同机位开手电」即可对比细节。在项目目录的 PowerShell 内运行以下任一命令，可直接从相应位置开始。

```powershell
.\build\Trace17.exe -- --view=mudroom
.\build\Trace17.exe -- --view=lane
.\build\Trace17.exe -- --view=backyard
```

![后院夜景实机画面](previews/period/baygarden.png)

## 二楼走查

沿木楼梯上楼，绕过扶手走进过道。主卧和前侧卧室的门相对，站在主卧门口能看见对面房间。书房和前侧卧室朝街，后侧卧室靠近主卧。对准墙壁开关按 **E**，可以分别控制三间卧室、书房、浴室和走廊的灯。按 **F** 使用手电。图集中的走廊和书房可以在同一机位切换开关灯画面。

二楼目前没有可核实的同期全景、勘查录像或平面图。[《明报》庭审报道](https://info.51.ca/articles/333035)刊出的住宅照片为后院、车库内门和侧巷。走廊初始关灯采用报道中受到质疑的一种说法。主卧被翻动有案卷依据，床垫侧翻来自节目转述。背包、床尾柜及电脑参考庭审旁听笔记。房间大小、家具款式和照明效果均包含推定。

本机试玩版也可直接从二楼开始。打开项目目录，在 PowerShell 运行下列任意一条命令。

```powershell
.\build\Trace17.exe -- --view=landing
.\build\Trace17.exe -- --view=master
.\build\Trace17.exe -- --view=study
```

![主卧与床架](previews/period/master.png)

![书房开灯后](previews/period/office_lit.png)

![一楼客餐厅复原](previews/period/parlour.png)

![地下室影音区复原](previews/period/screening.png)

## 开始

1. 先安装 [Git LFS](https://git-lfs.com/)，再用 `git clone` 获取仓库。网页上的 Download ZIP 可能缺少两棵树的网格。用 Godot 4.8 导入 `project.godot`，等资源导入完成后按 F5。Windows 试玩版不在仓库内，本机导出后位于 `build\Trace17.exe`。使用 Forward+ 渲染。首次启动可能需要等待着色器编译。
2. 点击地球上的红点或地址。游戏会在地球画面下提前准备街区。若红点正在转动，请等候几秒，准备好后会自动起飞。摄像机旋转、下降，穿过云层，从街区上空落到门前步道。空格或回车也可启动，飞行中再按一次即可跳过。
3. 按 W 沿步道走上台阶。看向门廊的白色双扇门，出现「推开前门」后按 E。复原模式下，进门靠左下楼可到地下室影音区，沿木楼梯右侧向里走，经过钢琴和餐桌，穿过门洞便是电视间。从餐桌旁回望前门可见上楼的梯段，梯脚旁的内门通往车库过道，下三级木阶再开门进入停车区。虚构模式沿用右侧楼梯的动线。门按门框固定的方向打开。若提示「请先让开门扇」，向旁边退一步再按 E。开关途中有人挡住时，门会暂停，等人让开后自动继续。
4. 复原模式中，避开房门和墙壁开关，按左键或 E 自由拍照，按 Tab 回看最近 12 张照片和拍摄位置对应的资料说明。
5. 虚构模式中，接近黄色编号牌，对准后按 E 拍照。同一编号可以重拍。按 Tab 回看照片和笔记。11 处记录全部拍摄后，仍可自由勘查。照片只保存在本次运行的内存中。

| 操作 | 按键 |
| --- | --- |
| 走动、环视 | WASD 或方向键、鼠标 |
| 快走、蹲下 | 按住 Shift、按住 C 或 Ctrl |
| 模式切换 | 地球起飞前按 F3 |
| 开关门、操作墙壁开关、拍照 | E 或左键 |
| 近距离观察 | 按住右键，用滚轮调节焦距 |
| 手电、隐藏界面 | F、H |
| 查看现场相册 | Tab 打开或返回，左右键或单击缩略图切换照片 |
| 操作提示、流畅模式、全屏 | F1、F2、F11 |
| 释放鼠标 | Esc，单击画面继续 |
| 退出 | Alt + F4 或关闭窗口 |

## 虚构模式实机画面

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
- 室内采用灰泥和乳胶漆表面纹理。天光由与窗洞同尺寸的矩形面光源提供，厨房灯管也是面光源，和室内灯具、动态全局光照配合。复原模式由室内顶灯、台灯和街灯主导，压低窗外天光与反射。傍晚模式保留穿过窗框和百叶的阳光。厨房与卧室增加了从窗外入射的柔和侧光。相机进入室内时会逐步调整测光、环境遮蔽和体积雾。地板与台面使用屏幕空间反射。车窗、漆面和室内玻璃使用局部反射探针。按住右键近摄时，相机会根据准星处碰撞面调整背景虚化。F2 流畅模式关闭景深、屏幕空间反射和天空反射。
- 脚步声按木地板、瓷砖、地毯、混凝土和草地分别合成，边界见 `scripts/player/footsteps.gd`。
- 复原模式的一楼有玄关、临街客餐厅、电视间、西侧起居区、餐厨区、客房、卫生间和双车库。二楼有三间卧室、临街书房及浴室。地下室有休闲区、洗衣和储物区。二楼室内门固定开启，车库外侧卷门固定关闭。可走动范围限于这栋住宅及其院落。其他建筑只作街景。此版专注勘查体验，未设置嫌疑人问讯、结案评分或存档。
- 默认使用原始分辨率、动态全局光照和体积雾。大窗口下若移动不流畅，按 F2 切换至降低三维分辨率的模式，再按恢复。界面分辨率不变。

## 开发与验证

复原模式下，`scripts/world/helen_mudroom.gd` 生成车库过道，`helen_lane.gd` 生成侧巷，`helen_bay.gd` 和 `helen_patio.gd` 分别生成后墙门窗与院内陈设。`scripts/interact/door.gd` 在开关前检查门扇经过的区域，移动中逐个物理帧检查玩家与门板的间距。`scripts/interact/helen_slider.gd` 通过直线滑轨计算后门的间距。

- `scenes/globe_intro.tscn` 是 F5 入口，`scripts/globe/` 控制地球、标记和飞行。`scenes/neighborhood.tscn` 运行时装配住宅及玩家，街区烘焙结果可在 `scenes/birchwood.scn` 里查看。
- 街区和室内资源在地球界面后台读取，建筑、植被、灯光与反射分帧准备。`scenes/helen.scn` 和 `scenes/arrival.scn` 分别存放复原模式和虚构模式的静态部件，`scenes/arrival_assets.json` 列出动态加载的资源。若区域影像丢失，可在项目根目录执行 `node tools/markham.mjs` 补齐，再重新导入。
- 住宅与房门分别由 `scripts/world/hero_house.gd`、`scripts/world/helen_*.gd` 和 `scripts/interact/door.gd` 控制。`scripts/world/helen_hall.gd`、`helen_dining.gd`、`helen_piano.gd` 构建楼梯厅与客餐厅，`television_room.gd` 负责电视间，`helen_lower.gd` 与 `den_*.gd` 构建地下室。证物位置和文字见 `scripts/world/crime_scene.gd`。相册在 `scripts/ui/field_view.gd`。
- 复原模式二楼由 `scripts/world/helen_upper.gd` 装配。`helen_primary.gd`、`helen_rear.gd`、`helen_pack.gd`、`helen_study.gd`、`helen_landing.gd` 负责家具、陈设与栏杆。`helen_light.gd` 管理六组开关，`--upper_only` 可单独验证室内通行、视线与灯光交互。
- 模型和声音已随工程提供。需要修改模型时，可用 Node.js 22 和 three 0.180.0 重建。生成器接受本地 three 包文件夹作为参数。音效使用 `node tools/render_field_audio.mjs` 生成。
- 下列回归走查要使用真实渲染器。它点击地图标记，走上台阶、打开前门、进屋并关门，往返二楼、地下室和车库，然后检查拍照、相册、手电和蹲下。复原模式会走到书房与地下室座椅前，测试自由拍照和相册容量。用 `--toggle_case` 在地图按 F3 进入虚构模式，检查原有的 11 处证物。用 `--fiction` 直接启动虚构模式。
- 本机 Windows 试玩版用 Godot 4.8 的 x86_64 Debug 模板导出。修改楼层与固定陈设后先运行 `godot --headless --path . --script res://tools/bake_arrival.gd` 重烘焙复原场景，再导出。需要更新虚构模式的静态部件时，在同一命令末尾追加 `-- --fiction` 单独烘焙。测试日志只保留在本机。
- 直接运行无需重新生成资产。重做沙发、床褥或车辆时请先依照 [CREDITS.md](CREDITS.md) 获取原始 GLB，按下列文件名放在本地 `build` 内。

```powershell
# 重烘焙复原场景后，直接检查门套、扶手、楼梯侧墙、踏面和楼板边缘的可见网格
godot --headless --path . --script res://tests/check_joinery.gd
godot --path . -- --walkthrough --shotdir=res://build/check --quit=300
# 快速检查每个出生点、完整门扇轨迹和开关时中途挡门的情形
godot --path . -- --view=foyer --walkthrough --clearance_only --quit=75
godot --path . -- --fiction --view=foyer --walkthrough --clearance_only --quit=75
godot --path . -- --view=foyer --walkthrough --grounds_only --quit=150
godot --path . -- --walkthrough --fast --toggle_case --shotdir=res://build/toggle --quit=195
# 按真实时间采样到取得控制权后 3 秒。不要使用录制视频的固定帧率模式
godot --path . --resolution 1600x900 -- --meter --autoclick=1.5 --quit=105
godot --path . -- --view=porch
godot --path . -- --view=street --walkthrough --storeys_only --quit=200
godot --path . -- --view=landing --walkthrough --upper_only --quit=120
godot --path . -- --view=master
godot --path . -- --view=lower
godot --path . -- --view=living
godot --headless --path . --export-debug "Windows Desktop" build/Trace17.exe
# 修改远景生成器后，重新烘焙街区
godot --path . -- --view=street --bake --quit=30
# 改动住宅静态部件或增添动态资源后，重新生成入场场景和资源清单，再导出
godot --headless --path . --script res://tools/bake_arrival.gd
godot --headless --path . --script res://tools/bake_arrival.gd -- --fiction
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
# 车库、侧巷和后院，含三个机位的手电对照
godot --path . --resolution 1080x1620 -- --view=foyer --lookbook=alley,alley_torch,carentry,carentry_torch --settle=2.38 --shotdir=res://previews/period --quit=90
godot --path . --resolution 1620x1080 -- --view=foyer --lookbook=mudroom,threshold_car,oaksteps,baygarden,baygarden_torch,gravel,backyard,stones,chairs,grill,glassway,lane,flagstones,drain,garage,bays --settle=2.18 --shotdir=res://previews/period --quit=140
# 二楼 22 个机位，开灯对照由 lookbook 临时切换墙壁开关并复原
godot --path . --resolution 1620x1080 -- --view=foyer --lookbook=stairs,landing,passage,passage_lit,threshold,railing,master,frame,bedside,dresser,upstairs,satchel,nightstand,rear,rear_lit,sports,office,office_lit,computer,studywide,shelves,scanner --settle=2 --shotdir=res://previews/period --quit=140
# 相同机位的游戏截图，运行后自动退出
godot --path . --resolution 1600x900 -- --fiction --view=street --lookbook=east,west,front,porch,garden,curb,police,sedan,driveway,verge,grass,oak,facade,shutters,steps,cladding,gable,utility,back,living,sofa,coffee,table,counter,bedwide,duvet --settle=2.15 --shotdir=res://previews/frames --quit=200
```
