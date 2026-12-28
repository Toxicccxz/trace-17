# 素材来源与许可

《余光》以本机已有的 `crime-scene-demo` 中的引擎脚本、住宅与社区、地球、扫描资源及相关着色器为基础。下方的素材说明沿用原工程记录。运行时不需要访问原工程。

门廊和室内装配参照本机 `no-ararat` 的 Pump Deep 与 Ultra 工作方式，使用本项目的 `tools/entry.mjs`、`tools/build_interiors.mjs` 生成入口、玄关、灯具及室内小物。`tools/bedroom.mjs`、`tools/lounge.mjs`、`tools/kitchen.mjs` 生成床品、家具、厨具。街边车辆及植物用 `tools/vehicle_fit.mjs` 和 `tools/field_trees.mjs` 加工下列作者作品。车辆标字及车牌也使用下方的 Helvetiker Regular。模型中的门牌与室内小字来自 Three.js 0.180.0 所附 Gentilis Bold 和 Helvetiker Regular 字形，许可随附在 [门牌字形](assets/entry/Gentilis-OFL.txt) 和 [室内文字](assets/trace_interiors/Helvetiker-License.txt)。`tools/render_field_audio.mjs` 合成气流、树叶与远处车声、室内环境和机械快门。界面调用系统字体。

Godot Engine 使用 MIT 许可。引擎说明见 [Godot License](https://godotengine.org/license/)。地图下钻时的近地农田、街道、案件人物与地址均为虚构。

## 街道车辆与轮胎

下列四个模型采用 [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/)。原始模型由作者在 Sketchfab 发布，通过 [Objaverse](https://huggingface.co/datasets/allenai/objaverse) 获取。游戏版本经过修改。分发时请保留作者、来源、许可链接和改动说明。

| 原作与作者 | 游戏中的改动 |
| --- | --- |
| [1995 Jaguar XJ12 LWB (X305)](https://sketchfab.com/3d-models/1995-jaguar-xj12-lwb-x305-4b8ca4f05be24825a49fb8ac6c3af730) · Fishboe | 摄影测量与实车照片辅助建模。调整朝向、尺度、车漆、车牌和玻璃，增补座椅、方向盘和仪表。 |
| [Lowpoly Generic SUV Police](https://sketchfab.com/3d-models/lowpoly-generic-suv-police-259fc16c23d548ba8d5802c563d8ebdc) · mk2design | 调整方向、尺度、牌照、灯具、轮胎和材质，增加警灯。 |
| [Lowpoly Generic SUV](https://sketchfab.com/3d-models/lowpoly-generic-suv-edc994ad28ed438cb365c0e0389ac177) · mk2design | 调整方向、尺度、车身颜色、玻璃、车轮和灯具。 |
| [Tire photo scan](https://sketchfab.com/3d-models/tire-photo-scan-d42a1b5b819a4065a9d9d71125f6a81a) · roko | 去除背景地面和内腔，极坐标重采样，保留实拍顶点色并适配两款 SUV 轮圈。 |

车漆蒙尘采用 ambientCG 的 [Surface Imperfections 017](https://ambientcg.com/view?id=SurfaceImperfections017)，CC0。警车和民用 SUV 的车身均为手工模型。上述许可仅适用于对应素材。

## 新增植物与表面

以下 Poly Haven 和 ambientCG 素材均为 CC0。场景同时使用实物扫描、实拍材质和手工模型，植被网格在游戏中按远近调整分支与叶片密度。

- [Island Tree 02](https://polyhaven.com/a/island_tree_02) 由 Rob Tuytel 扫描和处理，Rico Cilliers 清理和处理。[Fir Tree 01](https://polyhaven.com/a/fir_tree_01) 由 Rob Tuytel 摄影，Rico Cilliers 建模。[Tree Small 02](https://polyhaven.com/a/tree_small_02) 与 [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) 由 Rico Cilliers 制作，后者有 Rob Tuytel 指导。网格精简使用 [meshoptimizer](https://github.com/zeux/meshoptimizer) 的离线工具。
- Rico Cilliers 制作了 [Shrub 01](https://polyhaven.com/a/shrub_01)、[Shrub 02](https://polyhaven.com/a/shrub_02)、[Shrub 04](https://polyhaven.com/a/shrub_04) 和 [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01)。[Grass Medium 01](https://polyhaven.com/a/grass_medium_01)、[Dandelion 01](https://polyhaven.com/a/dandelion_01) 和 [Weed Plant 02](https://polyhaven.com/a/weed_plant_02) 由 Rob Tuytel 摄影，Rico Cilliers 建模。使用原作的透明遮罩。
- 草地采用 Amal Kumar 的 [Sparse Grass](https://polyhaven.com/a/sparse_grass)，卷曲的落叶取自 ambientCG 的 [Leaf Set 027](https://ambientcg.com/view?id=LeafSet027)。
- 墙面混合 [Beige Wall 002](https://polyhaven.com/a/beige_wall_002)（Dimitrios Savva 摄影，Rico Cilliers 处理）与 [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall)（Amal Kumar）。台面采用 Charlotte Baglioni 的 [Granite Tile](https://polyhaven.com/a/granite_tile)。
- 路面采用 [Asphalt 04](https://polyhaven.com/a/asphalt_04)（Sergej Majboroda 摄影，Jenelle van Heerden 处理）与 [Brushed Concrete 03](https://polyhaven.com/a/brushed_concrete_03)（Amal Kumar）。

## 地球影像

| 文件 | 来源 | 许可 |
|---|---|---|
| `assets/earth/earth_day.jpg` | NASA Visible Earth「Blue Marble」（经 Wikimedia Commons，`Whole_world_-_land_and_oceans_12000.jpg`），已缩放至 16384×8192 | 公有领域（NASA） |
| `assets/earth/earth_night.jpg` | NASA Earth Observatory「Black Marble / The Earth at Night」（经 Wikimedia Commons） | 公有领域（NASA） |
| `assets/earth/earth_clouds.jpg` | Solar System Scope，8K Earth Clouds（经 Wikimedia Commons） | **CC BY 4.0** —— 需署名：“Cloud texture © Solar System Scope (solarsystemscope.com), CC BY 4.0” |

开场画面右下角显示云层署名，发布时请保留。

## Poly Haven（polyhaven.com）—— CC0（公有领域）

**HDRI**：`evening_road_01_puresky`（当前使用）、`qwantani_late_afternoon_puresky`、`kloppenheim_01_puresky`

**PBR 贴图（2K）**：asphalt_02, beige_wall_001, ceiling_interior, concrete_pavement, dirty_carpet, floor_tiles_06, forest_leaves_02, grooved_concrete_driveway, leafy_grass, red_brick_03, roof_slates_03, weathered_plank_siding, white_planks_clean, wood_chips, wood_floor

本次重建使用的 2K 颜色、法线和 AO／粗糙度／金属度贴图均来自 Poly Haven，采用 CC0 许可。

- 家具使用 [Wood Table 001](https://polyhaven.com/a/wood_table_001) 和 [Romantic Veneer](https://polyhaven.com/a/romantic_veneer)。
- 纺织品使用 [Cotton Jersey](https://polyhaven.com/a/cotton_jersey)。
- 旧版程序树使用 [Bark Brown 01](https://polyhaven.com/a/bark_brown_01)。
- 厨房和浴室分别使用 [Floor Tiles 08](https://polyhaven.com/a/floor_tiles_08) 和 [Marble Tiles 02](https://polyhaven.com/a/marble_tiles_02)。

**模型（glTF，1K 贴图）**：ArmChair_01, ClassicConsole_01, CoffeeTable_01, Ottoman_01, Sofa_01, Television_01, baseball_bat, book_encyclopedia_set_01, cardboard_box_01, covered_car, dining_chair_02, dining_table, exterior_aircon_unit, fire_hydrant, grass_medium_01, hanging_picture_frame_01, mantel_clock_01, metal_trash_can, modern_ceiling_lamp_01, modular_electricity_poles, portable_searchlight, potted_plant_02, shrub_01, shrub_02, shrub_04, side_table_01, standing_picture_frame_01, street_lamp_01, throw_pillows_01, tree_small_02, wall_clock, wine_bottles_01, wooden_bookshelf_worn, jacaranda_tree, island_tree_02, grass_bermuda_01, weed_plant_02, nettle_plant, dandelion_01, dead_tree_trunk, dry_branches_medium_01

CC0 不要求署名，但仍建议在片尾致谢 Poly Haven 及各位作者。

## ambientCG（ambientcg.com）—— CC0（公有领域）

PBR 材质（2K，含置换贴图）：WoodSiding008（外墙护墙板）、RoofingTiles003（屋面瓦）、PaintedWood007A（油漆木线脚 / 门 / 百叶）、Grass004（草叶颜色）、ScatteredLeaves009（草坪落叶）
