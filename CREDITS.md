# 素材来源与许可

《余光》以作者早先的场景原型中的引擎脚本、住宅与社区、地球、扫描资源及相关着色器为基础。下方的素材说明沿用原工程记录。运行时不需要访问原工程。

门锁及室内装配使用本项目的 `tools/entry.mjs`、`tools/build_interiors.mjs` 生成入口、玄关、灯具及室内小物。`tools/bedroom.mjs`、`tools/lounge.mjs`、`tools/kitchen.mjs` 生成床品、家具、厨具。街边车辆及植物用 `tools/vehicle_fit.mjs`、`tools/vehicle_district.mjs` 和 `tools/field_trees.mjs` 加工下列作者作品。车辆标字及车牌也使用下方的 Helvetiker Regular。模型中的门牌与室内小字来自 Three.js 0.180.0 所附 Gentilis Bold 和 Helvetiker Regular 字形，许可随附在 [门牌字形](assets/entry/Gentilis-OFL.txt) 和 [室内文字](assets/trace_interiors/Helvetiker-License.txt)。`tools/render_field_audio.mjs` 合成气流、树叶与远处车声、室内环境和机械快门。界面调用系统字体。

Godot Engine 使用 MIT 许可。引擎说明见 [Godot License](https://godotengine.org/license/)。地球与区域定位采用真实遥感影像。门牌与地图定位参考 [York Region](https://ww4.yorkmaps.ca/locateit/AddressDirectory/Markham/Helen-Avenue/238.html)。临街外观参考 [Toronto Life 的公开照片](https://torontolife.com/city/jennifer-pan-revenge/)，未复制照片到工程。门廊、立面、楼梯、楼层和室内细节由 `scripts/world/helen_*.gd` 及室内生成器搭建。部分家具、空间关系和年代信息取自公开材料。

## 2010 年住宅复原依据

下表区分可核对的细节与为步行体验补足的部分。网页和档案只作研究参考，未把案卷影像、照片或录音嵌入工程。外部报道可能含案件细节。

| 区域 | 可查信息 | 游戏中的推定 |
| --- | --- | --- |
| 时间和住宅 | [安大略省上诉法院 2023 ONCA 362](https://www.minicounsel.ca/oca/2023/362) 记载 2010 年 11 月 8 日晚的时间顺序。[公开房产页](https://www.redfin.ca/on/markham/238-Helen-Ave-L3R-1K1/home/150954592)标明独栋，未列有效房间数量、面积或同期图纸。 | 22:14 是进入夜景的时间锚点。玩家看到的陈设综合了不同时刻的资料。灯具、天气、车库过道的位置和房间尺寸未经实测。[OpenStreetMap](https://www.openstreetmap.org/) 的建筑轮廓约宽 10.4 米、深 15.9 米，车库在西侧。游戏按这个宽度和深度重建，横向房间、楼梯和家具随之重新排列。轮廓后侧约 0.8 米的内缩没有做出来。 |
| 一楼客餐厅 | [澎湃号转载的黑白庭审图片](https://www.thepaper.cn/newsDetail_forward_12818411)可见画面左侧的木楼梯和护栏、前后延伸的木地板、深色高背餐椅、多臂吊灯、餐边柜、玻璃展示柜及右侧钢琴。 | 以 9 英尺层高为假定尺度，从照片量出相对位置：机位约高 2 米，门洞约宽 1.6 米，挂小幅画的墙在门洞墙之前约 2 米，墙后留有通往厨房和起居角的走廊。据此把楼梯改为贴墙起步、向镜头方向转弯的开敞弧形橡木梯，地下室梯口另设一段矮护栏。照片里能辨认的开关、装框画、烛台、餐垫、马蹄莲、深色半身像、小象、搭在椅背上的外套和折叠架按轮廓制作。弧线半径、转角 116 度、踏步尺寸、颜色和灯光为推定。照片中门洞左后方还有一扇带百叶的窗，游戏的平面在那里是内墙，没有还原。两幅墙上的画看不清内容，由本项目另画。相框内的图画使用下列公开馆藏。 |
| 一楼电视间 | [2014 年 12 月庭审旁听](https://jenniferpantrial.wordpress.com/2014/12/06/crowns-closing-at-pan-trial-part-1-all-accused-are-guilty-beyond-a-reasonable-doubt/)提到电视间的长沙发、相对的双人沙发、泡脚、厨房手袋，以及车库内两辆车。[2014 年 3 月庭审报道](https://info.51.ca/articles/333035)转述一楼北侧座位能看见前门的说法。 | 游戏让长沙发背后留有空隙，坐姿可望向门厅。沙发布料、电视机型、模拟节目、盆、手袋形状及落点、餐具、家具朝向和两辆车的外观。 |
| 车库与室内过道 | [《明报》2014 年 3 月 29 日报道中的车库内门照片](https://info.51.ca/articles/333035)显示三级木阶、右侧带圆头立柱的扶手、浅黄色墙面、方砖、深色地垫、两侧白色门扇及正面带两处黄铜五金的门。 | 台阶、栏杆和门板按照片中相对比例重建。照片没有交代过道在屋内的位置。按 10.4 米的总宽，车库停两辆车后没有并排放过道的余地，所以放在车库后面，西侧的门做成通往侧巷的边门。门后空间、顶灯和门扇用途为推定。车库的两台车参考旁听记录，外形、工具与收纳位置均未从此图确认。 |
| 后院 | [同一报道中的后院照片](https://info.51.ca/articles/333035)可见暖浅色砖、突出墙面的玻璃门、窄侧窗、灯具、弧形台阶、深色鞋状物、多规格铺路砖、叠椅、桌子和右侧棚架。 | 空间进深、推拉方向、暗部物品的种类和盘点数量均为推定。遮棚下按烧烤架和收纳桶布置。院落远端保留游戏中的围栏，树木和灌木取自项目已有素材。 |
| 车库一侧的窄巷 | [同一报道中的房屋侧巷照片](https://info.51.ca/articles/333035)显示两栋房屋之间的砖墙、白色落水管、排水构件、铺路板、碎石、蓝色格栅物、近处草地和落叶。 | 相邻建筑的完整形状、巷道长宽和远端景物为推定。画面中的黄色勘查标记和标带属于记录现场时的布置，复原夜景中省略。 |
| 室外照明 | 后院和侧巷照片可观察物体轮廓及相对位置，无法确定案发时的实际照度和光源状态。 | 夜景以亮起的后门壁灯、室内透光、巷口暖光和较冷的天空散射光模拟。图集是游戏实机截图，原照片通过报道链接查阅，未嵌入游戏。 |
| 楼上走廊 | [加拿大最高法院公开案卷中答辩方书状第 31–32 段](https://www.scc-csc.ca/pdf/case-documents/40839/FM020_Respondent_Appellant-Cross-Appeal_Jennifer-Pan.pdf#page=13)引用楼上走廊、卧室与栏杆的证词。[2014 年 3 月 29 日《明报》报道](https://info.51.ca/articles/333035)中，父亲称走廊灯未开，房内和楼下有光。这段证词受到质疑。 | 保留从主卧方向到侧卧门口的视线，走廊顶灯初始关闭。该报道的三张住宅图为后院、车库内门和侧巷。仅参考车库内门照片中的木栏杆、黄铜圆把手和白色门板，无法由此确认二楼款式。 |
| 主卧及衣帽间 | [同一书状第 32 段](https://www.scc-csc.ca/pdf/case-documents/40839/FM020_Respondent_Appellant-Cross-Appeal_Jennifer-Pan.pdf#page=13)和[庭审旁听](https://jenniferpantrial.wordpress.com/2014/12/06/crowns-closing-at-pan-trial-part-1-all-accused-are-guilty-beyond-a-reasonable-doubt/)提到主卧被翻动和牛仔裤。[Casefile 第 50 期](https://casefilepodcast.com/case-50-jennifer-pan/)的[二手转写](https://podscribe.app/feeds/https-audioboomcom-channels-4940872rss/episodes/e4e3cadb0a256ca5b1db8e9e2f2e1988)还提到床垫侧翻、抽屉被拉出。 | 床垫侧翻仅作一种解读。木床、床架朝向、地毯、衣物、眼镜、柜斗的落点均为场景设计。未取得二楼勘查照片。 |
| 两间侧卧 | [9 月 7 日旁听笔记](https://jenniferpantrial.wordpress.com/2014/09/07/jennifer-pan-recounts-her-version-of-november-8-2010/)记下关于床尾柜、浅蓝色背包的陈述。[辩方陈词旁听](https://jenniferpantrial.wordpress.com/2014/12/03/final-submission-of-jennifer-pan-part-two-many-refused-to-give-jennifer-pan-a-fighting-chance/)提到后侧房间与凌乱床单。卧室电视来自上述播客的转述。 | 前卧的具体位置、灯具和电视节目、背包款式、后卧的旅行包、篮球、床单颜色和书柜均为推定。 |
| 书房 | [12 月 6 日庭审旁听](https://jenniferpantrial.wordpress.com/2014/12/06/crowns-closing-at-pan-trial-part-1-all-accused-are-guilty-beyond-a-reasonable-doubt/)提到父亲在书房用电脑。[12 月 9 日旁听](https://jenniferpantrial.wordpress.com/2014/12/09/crowns-closing-at-pan-trial-part-2-convict-co-accused-of-first-degree-murder/)转述街对面监控在 22:02 左右拍到二楼书房亮灯约一分钟。 | 书房朝街，进入场景时顶灯关闭。电脑、打印机、文件柜、台历等均为年代布景。书房与主卧相邻的说法来自播客，采用主卧附属衣帽间与书房共墙的布局。 |
| 二楼格局及光照 | 没有查到可核实的二楼警方勘查录像、完整室内照片或同期平面图。邻居监控和讯问室录像不能确认二楼室内的陈设。 | 房间进深、门的数量与位置、卫浴分隔、衣帽间和窗户大小均为推定。灯光使用房内灯、楼梯间反射和窗外光近似。可交互开关供玩家观察，图集中开灯画面标有说明。 |
| 地下室 | [九月旁听文章中的现场照片](https://jenniferpantrial.wordpress.com/2014/09/24/pan-on-the-stand-day-7-testimony-wraps-defense-case-for-pan-closed-co-accused-up-next/)可见皮质躺椅、杯座、脚托、电视、音响、花瓶、毯子与红褐色地板。[勘查员证词的旁听转述](https://jenniferpantrial.wordpress.com/2014/10/14/defence-for-mylvaganam-blood-and-scars/)另提及黑色按摩椅与健身球。[转载的较完整黑白照片](https://www.thepaper.cn/newsDetail_forward_12818411)补充了机顶摆饰、音响架附近的带罩物件和浅色小花纹。 | 依照片相对比例建模，透明罩唱机、纸册或织物、小摆件等是对模糊物体的解读。相片边缘以外的第四席、按摩椅和球的位置、洗衣及储物区为补全。电视、音箱、音响架和躺椅的前后次序以照片为准，品牌、旋钮、唱片名和布料褶皱为自拟。未表现伤亡者和伤情。 |
| 街道与邻宅 | 报道中的夜间街景照片可见同类砖房、弯臂路灯和前院。[OpenStreetMap](https://www.openstreetmap.org/) 的轮廓给出相邻地块的宽度、深度和间距。 | 街道两侧重做为 2002 年前后安大略省常见的两层砖房，另补社区信箱、路灯、消防栓、井盖和行道树。没有照片的房屋，立面、砖色和灯光为推定。路灯间距、树的位置、门牌旁的陈设和停放车辆也是推定。屋后服务巷及巷内车库未制作。 |
| 月光 | 2010 年 11 月 6 日为新月，案发当晚的细月牙早已落下。 | 夜空不再使用偏蓝的月光，只保留街灯映在薄霾上的微弱暖光。当晚的云量没有查证。 |

**邻宅只用于比较尺度。** 未找到 238 号同期室内图纸。[218 Helen 的房间表](https://www.zolo.ca/markham-real-estate/218-helen-avenue)将家庭厅列为 3.40 × 4.83 米。[262 Helen 的房间表](https://www.gta-homes.com/markham-real-estate/262-helen-avenue/)将家庭厅列为 4.57 × 3.47 米、地下室娱乐区列为 4.57 × 3.82 米。两处都将家庭厅与会客、餐饮空间分别列出。复原中的电视间约 4.28 × 4.20 米，地下室影音角约 4.32 × 4.43 米，尺寸为游戏取值。没有将邻宅的壁炉、地下室隔间或翻新后的装修当作本宅事实。

**同街户型。** 除上面两户外，也查看了 Helen Avenue 其他房源的公开房间表和文字描述，用来确认这一带同期住宅常见的做法：双扇入户门、弧形楼梯、客厅与餐厅相连、家庭厅另设、窄条实木地板、厨房铺瓷砖。这些只能说明同类房屋的情况，不能证明 238 号也是如此。厨房瓷砖、喷涂天花、门厅钥匙板、拖鞋、插座、温控器和回风口均属此类推定。

**没有找到的资料。** 没有查到 238 号的平面图、成交时的室内照片，也没有查到可核实的警方室内勘查录像。

**图像与时间。** 转载图片和旁听记录并非完整原始勘查档案。黑白图用于核对明暗关系和遮挡，低清彩照辅助判断地板、座面与被面色相。灯光按模拟夜景设置，拍照时的曝光、闪光及现场灯具状态均不可考。游戏不复制人物、伤情、勘查标注或真实照片。

[警方问询录像的公开转载](https://www.youtube.com/watch?v=CfnEO-6Ca7U)及 [TIME 对纪录片素材的报道](https://time.com/6965523/6965523/)不能用来测量各房间。此次未核实完整的警方室内勘查录像，也没有把影视重演当成现场照片。卫星底图用于定位，年代与夜景时点不同。

## 客厅、厨房与卧室

沙发与床品由原作者在 Sketchfab 发布，通过 [Objaverse](https://huggingface.co/datasets/allenai/objaverse) 获取，按 [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/) 使用。分发游戏或改编网格请保留以下署名、原作链接、许可及改动说明。

- 3dimentionalben，[Modern Sofa](https://sketchfab.com/3d-models/modern-sofa-ac92f6e97eaa43c4ad6cb8f7c65ac43f)，[原始 GLB](https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-033/ac92f6e97eaa43c4ad6cb8f7c65ac43f.glb)。`tools/sofa_fit.mjs` 分离靠枕、坐垫、扶手与框架，调整尺寸和靠枕位置，沿用原作的遮蔽图。项目另制披毯、流苏与织物材质。
- thethieme，[Messy bed 2.0 (with wall mounted backboard)](https://sketchfab.com/3d-models/messy-bed-20-with-wall-mounted-backboard-a2b2645701c94fa49e65661806219c6b)，[原始 GLB](https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-114/a2b2645701c94fa49e65661806219c6b.glb)。`tools/bedding.mjs` 提取枕头、床单、被褥等层，细分并适配本项目床架，调整翻折和下垂部分。保留原作的颜色、法线与遮蔽细节，叠加实拍织物。

下列素材取自 [Poly Haven](https://polyhaven.com/license)，均为 CC0。家具采用作者建模、实拍纹理和项目内定制网格相结合的方法。未确认采集方式的模型不标注为整件扫描。

- Ethan Place 的 [Wooden Table 01](https://polyhaven.com/a/WoodenTable_01) 用作茶几，适配原桌面高度与占地，使用 4K 贴图。DaDrood 的 [Binder Notebook](https://polyhaven.com/a/binder_notebook) 使用合拢版本。书封与花瓶来自 James Ray Cock 的 [Decorative Book Set 01](https://polyhaven.com/a/decorative_book_set_01) 和 [Ceramic Vase 01](https://polyhaven.com/a/ceramic_vase_01)。
- colormass 拍摄、Rico Cilliers 处理的 [Rough Linen](https://polyhaven.com/a/rough_linen)、[Poly Wool Herringbone](https://polyhaven.com/a/poly_wool_herringbone)、[Waffle Pique Cotton](https://polyhaven.com/a/waffle_pique_cotton) 和 [Wool Boucle](https://polyhaven.com/a/wool_boucle) 提供纱线颜色、法线和表面反射信息。
- Jenelle van Heerden 的 [American Walnut Veneer](https://polyhaven.com/a/american_walnut_veneer)、[Red Oak Veneer](https://polyhaven.com/a/red_oak_veneer) 用于木作。Dimitrios Savva 拍摄、Rico Cilliers 处理的 [Wood Table Worn](https://polyhaven.com/a/wood_table_worn) 与 [Wood Cabinet Worn Long](https://polyhaven.com/a/wood_cabinet_worn_long) 用于边桌及橱柜。[Long White Tiles](https://polyhaven.com/a/long_white_tiles) 由 Sergej Majboroda 拍摄、Jenelle van Heerden 处理。
- 电炉、搪瓷锅和砧板分别来自 Kuutti Siitonen 的 [Electric Stove](https://polyhaven.com/a/electric_stove)、[Pot Enamel 01](https://polyhaven.com/a/pot_enamel_01) 和 [Wooden Cutting Board](https://polyhaven.com/a/wooden_cutting_board)。另有 SV Garip 的 [Vintage Electric Kettle](https://polyhaven.com/a/vintage_electric_kettle) 与 Ronnie Barter 的 [Wooden Spoon](https://polyhaven.com/a/wooden_spoon)。橱柜、台面开孔及相关配件由本项目按室内尺寸装配。

以下馆藏影像由 The Metropolitan Museum of Art 以 [Open Access](https://www.metmuseum.org/about-the-met/policies-and-documents/open-access) 公开，馆藏记录标为 Public Domain。地毯着色器对 [Indo-Persian carpet with medallions](https://www.metmuseum.org/art/collection/search/461320) 的端部花纹做镜像拼接，结合织纹和磨损。装框画采用 John Frederick Kensett 的 [Study of Beeches](https://www.metmuseum.org/art/collection/search/11322)、[Birch Tree, Niagara](https://www.metmuseum.org/art/collection/search/11306)、[Lake George](https://www.metmuseum.org/art/collection/search/11311)，George Inness 的 [Autumn Oaks](https://www.metmuseum.org/art/collection/search/11227)，Auguste Renoir 的 [Still Life with Flowers and Prickly Pears](https://www.metmuseum.org/art/collection/search/441104)，以及 Paul Cézanne 的 [Still Life with Apples and Pears](https://www.metmuseum.org/art/collection/search/435883)。

## 街道车辆与轮胎

下列车辆及零件均采用 [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/)。原始模型由作者在 Sketchfab 发布，通过 [Objaverse](https://huggingface.co/datasets/allenai/objaverse) 获取。游戏版本经过修改。分发时请保留作者、来源、许可链接和改动说明。

| 原作与作者 | 游戏中的改动 |
| --- | --- |
| [Test Car Scan](https://sketchfab.com/3d-models/test-car-scan-4310272e1561423788e7d569ae5a0fd8) · sheepfilms | 车道中的 Audi A4 实车摄影测量模型。削去地面，去噪、精简网格、补车顶和车窗，换牌并调整两辆车的表面反射和颜色。[原始 test.glb](https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-059/4310272e1561423788e7d569ae5a0fd8.glb) |
| [2001 CVPI Sheriff Game Prop](https://sketchfab.com/3d-models/2001-cvpi-sheriff-game-prop-219e25d6174745ae8d9c37f53aafea03) · 8sianDude | 街边巡逻车。调整车身姿态、材质与灯光，适配车牌及警灯闪烁。车身条纹和字样改为约克区警察样式，由 `tools/patrol_livery.sh` 绘制，车号和车牌为虚构。案发当晚 22:14 街上没有警车，这辆车属于游戏布景。[原始 crown.glb](https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-004/219e25d6174745ae8d9c37f53aafea03.glb) |
| [1995 Jaguar XJ12 LWB (X305)](https://sketchfab.com/3d-models/1995-jaguar-xj12-lwb-x305-4b8ca4f05be24825a49fb8ac6c3af730) · Fishboe | 摄影测量与实车照片辅助建模。调整朝向、尺度、车漆、车牌和玻璃，增补座椅、方向盘和仪表。 |
| [Lowpoly Generic SUV Police](https://sketchfab.com/3d-models/lowpoly-generic-suv-police-259fc16c23d548ba8d5802c563d8ebdc) · mk2design | 保留于模型生成器，试玩版不加载这款警用 SUV。调整方向、尺度、牌照、灯具、轮胎和材质，增加警灯。 |
| [Lowpoly Generic SUV](https://sketchfab.com/3d-models/lowpoly-generic-suv-edc994ad28ed438cb365c0e0389ac177) · mk2design | 调整方向、尺度、车身颜色、玻璃、车轮和灯具。 |
| [Tire photo scan](https://sketchfab.com/3d-models/tire-photo-scan-d42a1b5b819a4065a9d9d71125f6a81a) · roko | 去除背景地面和内腔，极坐标重采样，保留实拍顶点色并适配两款 SUV 轮圈。 |

车漆蒙尘采用 ambientCG 的 [Surface Imperfections 017](https://ambientcg.com/view?id=SurfaceImperfections017)，CC0。警车和民用 SUV 的车身均为手工模型。上述许可仅适用于对应素材。

## 新增植物与表面

以下 Poly Haven 和 ambientCG 素材均为 CC0。场景同时使用实物扫描、实拍材质和手工模型，植被网格在游戏中按远近调整分支与叶片密度。

- [Island Tree 01](https://polyhaven.com/a/island_tree_01)、[Island Tree 03](https://polyhaven.com/a/island_tree_03) 由 Rob Tuytel 扫描，Rico Cilliers 参与清理。树根、近景树皮采用 Rob Tuytel 的 [Pine Roots](https://polyhaven.com/a/pine_roots) 与 [Tree Bark 03](https://polyhaven.com/a/tree_bark_03)。花坛使用 Rico Cilliers 的 [Shrub 03](https://polyhaven.com/a/shrub_03)。网格已去底、分层、简化并按距离分配，枝叶按秋季调整色调。
- 草坪使用 Charlotte Baglioni 的 [Grass Ground](https://polyhaven.com/a/grass_ground)、ambientCG 的 [Ground 037](https://ambientcg.com/view?id=Ground037) 地表摄影测量纹理和 [Foliage 008](https://ambientcg.com/view?id=Foliage008) 光度立体素材。草叶沿透明遮罩采样轮廓，在引擎中弯曲成形。
- 主屋外墙使用 ambientCG 的 4K [Wood Siding 009](https://ambientcg.com/view?id=WoodSiding009) 摄影测量材质，按木板行高对位，窗洞、板缝与百叶由 `scripts/world/field_house.gd` 装配。另用 Dimitrios Savva 的 [Weathered Peeling Timber](https://polyhaven.com/a/weathered_peeling_timber) 和 [Rough Concrete](https://polyhaven.com/a/rough_concrete)、Jan Burghardt 的 [Brick Wall 006](https://polyhaven.com/a/brick_wall_006) 和 Rob Tuytel 的 [Roof Slates 03](https://polyhaven.com/a/roof_slates_03)。
- 屋外配件包括 Maxim Domnin 的 [Modular Metal Gutter](https://polyhaven.com/a/modular_metal_gutter)、Kuutti Siitonen 的 [Garden Hose Wall Mounted 01](https://polyhaven.com/a/garden_hose_wall_mounted_01)、Rico Cilliers 与 Yann Kervran 的 [Power Box 01](https://polyhaven.com/a/power_box_01)、Amal Kumar 的 [Planter Pot Clay](https://polyhaven.com/a/planter_pot_clay) 和 Kirill Sannikov 的 [Painted Wooden Bench](https://polyhaven.com/a/painted_wooden_bench)。按房屋尺寸选择零件并调整安装位置。
- [Island Tree 02](https://polyhaven.com/a/island_tree_02) 由 Rob Tuytel 扫描和处理，Rico Cilliers 清理和处理。[Fir Tree 01](https://polyhaven.com/a/fir_tree_01) 由 Rob Tuytel 摄影，Rico Cilliers 建模。[Tree Small 02](https://polyhaven.com/a/tree_small_02) 与 [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) 由 Rico Cilliers 制作，后者有 Rob Tuytel 指导。网格精简使用 [meshoptimizer](https://github.com/zeux/meshoptimizer) 的离线工具。
- Rico Cilliers 制作了 [Shrub 01](https://polyhaven.com/a/shrub_01)、[Shrub 02](https://polyhaven.com/a/shrub_02)、[Shrub 04](https://polyhaven.com/a/shrub_04) 和 [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01)。[Grass Medium 01](https://polyhaven.com/a/grass_medium_01)、[Dandelion 01](https://polyhaven.com/a/dandelion_01) 和 [Weed Plant 02](https://polyhaven.com/a/weed_plant_02) 由 Rob Tuytel 摄影，Rico Cilliers 建模。使用原作的透明遮罩。
- 草地采用 Amal Kumar 的 [Sparse Grass](https://polyhaven.com/a/sparse_grass)，卷曲的落叶取自 ambientCG 的 [Leaf Set 027](https://ambientcg.com/view?id=LeafSet027)。
- 墙面混合 [Beige Wall 002](https://polyhaven.com/a/beige_wall_002)（Dimitrios Savva 摄影，Rico Cilliers 处理）与 [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall)（Amal Kumar）。台面采用 Charlotte Baglioni 的 [Granite Tile](https://polyhaven.com/a/granite_tile)。
- 路面采用 [Asphalt 04](https://polyhaven.com/a/asphalt_04)（Sergej Majboroda 摄影，Jenelle van Heerden 处理）与 [Brushed Concrete 03](https://polyhaven.com/a/brushed_concrete_03)（Amal Kumar）。

## 项目内生成的磨损与噪声

`assets/wear/` 的污渍、划痕、指印和细噪声贴图由 `tools/wear_maps.mjs` 按固定随机种子生成，不含外部图像。地板、墙面、瓷砖、地毯、砖墙与路面用它们叠加逐块色差、勾缝积灰、擦痕和裂纹，以避开整张贴图重复的痕迹。地下室的毯子、被单、盖布和靠枕由 `tools/den_cloth.mjs` 做布料模拟得到。胶片颗粒、色度噪声和高光眩光在 `shaders/post_film.gdshader` 中模拟 2010 年前后的摄像机画面，未使用任何纪录片素材。

## 地图数据

街道走向、住宅轮廓与门牌的相对位置参考 © [OpenStreetMap](https://www.openstreetmap.org/copyright) 贡献者的数据，按 [ODbL](https://opendatacommons.org/licenses/odbl/) 提供。仅用于测量，未在工程中附带地图数据。

## 地球影像

| 文件 | 来源 | 许可 |
|---|---|---|
| `assets/earth/earth_day.jpg` | NASA Visible Earth「Blue Marble」（经 Wikimedia Commons，`Whole_world_-_land_and_oceans_12000.jpg`），已缩放至 16384×8192 | 公有领域（NASA） |
| `assets/earth/earth_night.jpg` | NASA Earth Observatory「Black Marble / The Earth at Night」（经 Wikimedia Commons） | 公有领域（NASA） |
| `assets/earth/earth_clouds.jpg` | Solar System Scope，8K Earth Clouds（经 Wikimedia Commons） | **CC BY 4.0** —— 需署名：“Cloud texture © Solar System Scope (solarsystemscope.com), CC BY 4.0” |

开场画面右下角显示云层署名，发布时请保留。

`assets/earth/markham_8.jpg`、`markham_10.jpg` 与 `markham_12.jpg` 使用 [EOxCloudless](https://cloudless.eox.at) 2016 年版，署名与许可如下。

EOxCloudless https://cloudless.eox.at by EOX IT Services GmbH (Contains modified Copernicus Sentinel data 2016). [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Source and licence](https://cloudless.eox.at/license-non-commercial).

`assets/earth/markham_14.jpg` 使用 [Geospatial Ontario Imagery Data Services](https://www.arcgis.com/home/item.html?id=ff68b90cc7ae4168b7c8d10b87d10d2d) 2023–2027 数据集。`markham_16.jpg` 使用 [Ontario Imagery Web Map Service](https://geohub.lio.gov.on.ca/datasets/lio::ontario-imagery-web-map-service-oiwms/about)。

Contains information licensed under the [Open Government Licence – Ontario](https://www.ontario.ca/page/open-government-licence-ontario).

`tools/markham.mjs` 以 [York Region 地址目录](https://ww4.yorkmaps.ca/locateit/AddressDirectory/Markham/Helen-Avenue/238.html) 所载位置为中心，在 EPSG:3857 坐标系裁取五级影像。游戏在本地对这些影像进行分层混合与调色。航拍、卫星资料来自不同时期，非实时场景。影像提供方与游戏情节无关。

## Poly Haven（polyhaven.com）—— CC0（公有领域）

**HDRI**：`evening_road_01_puresky`（当前使用）、`qwantani_late_afternoon_puresky`、`kloppenheim_01_puresky`

**PBR 贴图（2K）**：asphalt_02, beige_wall_001, ceiling_interior, concrete_pavement, dirty_carpet, floor_tiles_06, forest_leaves_02, grooved_concrete_driveway, leafy_grass, red_brick_03, roof_slates_03, weathered_plank_siding, white_planks_clean, wood_chips, wood_floor

下列 2K 颜色、法线和 AO／粗糙度／金属度贴图来自 Poly Haven，采用 CC0 许可。

- 家具使用 [Wood Table 001](https://polyhaven.com/a/wood_table_001) 和 [Romantic Veneer](https://polyhaven.com/a/romantic_veneer)。
- 纺织品使用 [Cotton Jersey](https://polyhaven.com/a/cotton_jersey)。
- 旧版程序树使用 [Bark Brown 01](https://polyhaven.com/a/bark_brown_01)。
- 厨房和浴室分别使用 [Floor Tiles 08](https://polyhaven.com/a/floor_tiles_08) 和 [Marble Tiles 02](https://polyhaven.com/a/marble_tiles_02)。

**模型（glTF，1K 贴图）**：ArmChair_01, ClassicConsole_01, CoffeeTable_01, Ottoman_01, Sofa_01, book_encyclopedia_set_01, cardboard_box_01, covered_car, dining_chair_02, dining_table, fire_hydrant, grass_medium_01, hanging_picture_frame_01, mantel_clock_01, metal_trash_can, modern_ceiling_lamp_01, modular_electricity_poles, portable_searchlight, potted_plant_02, shrub_01, shrub_02, shrub_04, side_table_01, standing_picture_frame_01, street_lamp_01, throw_pillows_01, tree_small_02, wall_clock, wine_bottles_01, wooden_bookshelf_worn, jacaranda_tree, island_tree_02, grass_bermuda_01, weed_plant_02, nettle_plant, dandelion_01, dead_tree_trunk, dry_branches_medium_01

CC0 不要求署名，但仍建议在片尾致谢 Poly Haven 及各位作者。

## ambientCG（ambientcg.com）—— CC0（公有领域）

PBR 材质（2K，含置换贴图）：WoodSiding008（外墙护墙板）、RoofingTiles003（屋面瓦）、PaintedWood007A（油漆木线脚 / 门 / 百叶）、Grass004（草叶颜色）、ScatteredLeaves009（草坪落叶）
