# Story Jam · B 站（Toy）网页版

## 导出

Windows（PowerShell，在工程根目录运行；`-Godot` 指向 Godot 4.7 带 `_console` 的 exe，也可以设环境变量 `GODOT`）：

```powershell
powershell -ExecutionPolicy Bypass -File bilibili\export_web.ps1 -Godot "D:\Godot\Godot_v4.7-stable_win64_console.exe"
```

默认导出到「桌面\story_jam导出\B站版」下的 `story_jam_web\` 和 `story_jam_web.zip`，可以用 `-Dest` 改。
第一次用要在 Godot 编辑器里装 Web 导出模板。zip 超过 50MB 脚本会提醒（见下面「体积」）。

Mac：

```bash
bash bilibili/export_web.sh
```

会生成 `~/Desktop/程序programs/小游戏/story_jam/导出/B站版/` 下的 `story_jam_web/` 和 `story_jam_web.zip`
（约 77MB，上传 Toy 用这个 zip）。放在那里是照《Bilibili Toy 使用手册》第六节的约定。
每次上传都要升版本号（一次上传只升一次）：先改 `bilibili/VERSION`，导出时间（北京时间）由脚本自动加在后面，
显示在加载画面和选线界面的左上角。上传图标用 `bilibili/toy_icon_500.png`（500×500），4:3 的封面还没有。

本地试玩：在 `story_jam_web/` 里 `python3 -m http.server`，打开 `http://localhost:8000/index.html`。

## 网页版多了什么

- **触屏按键**（`Stories/Shared/Touch/touch_pad.gd`，自动加载 `TouchPad`）：只在触屏设备上出现。
  按下去等于按对应的键盘键，所以各关读键盘的代码没改。
  - 底座是电梯数字面板（`Assets/Edited/数字面板.png`），方向键用跳舞关的绿 / 红箭头（P1 绿、P2 红），按下亮一圈暖黄。
  - 扔东西 / 打怪兽：单人左下 ← →、右下 ↑ 扔；双人每人一排四个。
  - 跳舞：单人拆成左右两半（← ↓ | ↑ →）；双人每人四个键正对自己的四条轨道。
  - 天台对决：左边十字键，右边 B / A。弹幕：左下模拟摇杆（360 度，推得越远走得越快，按住后手指可以拖出摇杆外；`TouchPad.stick`），右下「慢」。QTE：整屏随便点。
  - 规则页的按键说明在手机上换成屏幕按键的写法，要按的就是屏幕按键；出规则时按键先收起来，进关再摆出来。
  - 点屏幕 = 点鼠标由 TouchPad 转发（项目里关掉了 Godot 自带的「触摸当鼠标」），这样按屏幕按键不会顺带点掉对话。
  - 想换成专门画的按键：把底座图和箭头换掉就行（`PANEL`、`ARROW_P1`、`ARROW_P2`），九宫格边距是 `PANEL_MARGIN`。
- **Toy SDK**（`Stories/Shared/Web/toy.gd`，自动加载 `Toy`）：经 `shell.html` 的 `window.gameToy` 调用，Godot 每帧去取结果。
  作者 UID 和介绍视频 BV 号是这里的 `AUTHOR_MID`、`VIDEO_BVID`。**介绍视频发了以后把 BV 号填进 `VIDEO_BVID`**，「介绍视频」按钮才会出现。
- **存档 + 云存档**（`Stories/Shared/Web/save_data.gd`，自动加载 `SaveData`）：记达成的结局（3 个）、画质设置、开局关注卡片弹过没有。
  本地 `user://save.json`，网页版把结局同步一份到 Toy 云存储（键名 `story_jam_save`）。启动时读回来合并（结局取并集），
  合并完之前不往云端写；没登录 / 读失败就整局不碰云端，也不挡开局。只在打出结局时写。
- 没有排行榜（2026-10-14 定：这个游戏用不上）。
- **关注入口**（不锁任何内容：Toy 规定不能拿关注 / 点赞 / 三连锁基础功能，违反会下架）：
  - 四位作者：本2兔、罗马特、小名是木木、小高星。有主页的三位名字能点，去各自的 B 站主页；罗马特不发视频，
    只写名字（名单在 `toy.gd` 的 `AUTHORS`，UID 留空就是不能点）。
  - 第一次进游戏弹一次「喜欢的话，可以关注一下我们」，点别处就跳过，之后不再弹（`thanks_card.gd` 的 `show_follow_prompt`）。
  - **打完一条线、第一次去玩另一条线时**（这条线没打出过结局、另一条打出过），还没关注就弹一张「要去另一条线了」
    （`show_second_route_prompt`，每次打开游戏最多一次）。正中大按钮「去关注本2兔」跳到本2兔主页，
    之后每 2 秒问一次关注状态；关注上了就翻到第二页「谢谢关注！本期视频的参与者」：罗马特、小名是木木、小高星
    （有主页的能点），底下「继续游戏」。查不到关注状态时（手机浏览器），点过「去关注」再点「继续」也会翻到第二页。
    第一页右下角「先不了，直接玩」随时能跳过（Esc 也行）。
    SDK 没有一键关注，App 里另外提示可以点下面那条栏里的「关注」。
    **不能改成「不关注就不能玩」**：《Toy 开发者 FAQ》和用户协议都写了「不得以锁死基础功能为条件提供附加体验」，
    也不推荐在主线上强制关注。
  - 选线界面底下一行；通关后的「感谢游玩」卡片上先突出这条线的作者（`ROUTE_AUTHORS`），再列全部。
  - 感谢语跟着关注 / 三连状态变。SDK 只查得到玩家有没有关注上传 Toy 的号（这个版本是本2兔，`toy.gd` 的 `AUTHOR_MID` / `UPLOADER`），别人的查不到。**上传必须用本2兔的号**，换号上传要一起改这两个常量。
  - 在 B 站 App 里用 `toy.navigate`，其他地方新开标签页。
- **片尾卡片的两个可选入口**（`toy.gd` 里的常量留空就不显示）：
  - 投票：`VOTE_OPUS_ID` 填一条带「投票」组件的 B 站动态 id。SDK 不能发评论、也读不到投票结果，
    所以票投在那条动态里，结果也在那里看。App 里 Toy 下方本来就有评论栏，也可以让玩家去那里说。
  - 作者们的其他作品：`OTHER_TOYS` 填 `{title = "《游戏名》", slug = "Toy 访问路径"}`，点了用 `toy.navigate` 跳到那个 Toy。
    Toy 之间互相跳转是允许的；Toy 里不能放广告，所以写成作品推荐、只放在片尾。
- Toy 规则和 SDK 接口整理成了 Claude 的 skill：`.claude/skills/bilibili-toy/`。
- **画质**：选线界面右上角「画质：标准 / 流畅」，手机默认流畅。流畅时网页只按游戏 2 倍分辨率（1280×720）渲染，一次性粒子只放 40%。
- **手机稳定性**：帧率封顶 60；超过 10 秒的声音一律流式播放（`Toy._stream_if_long`，网页版默认会把整首歌解码进内存不释放，
  几首歌就能把 App 撑到闪退）；程序生成的提示音按参数缓存，不再每下现做一个。
- **不沉浸、不强制横屏**：App 底下那条点赞、评论栏要留着。竖屏时提示一次「建议横屏」，点一下就收起。
- **手机浏览器全屏**：不在 App 里的手机浏览器，第一次点屏幕时进全屏、藏掉地址栏（安卓顺便锁横屏）。浏览器只允许点击时进全屏，
  做不到一打开就全屏；iPhone Safari 不支持网页全屏。玩家自己退出就不再拉回去。电脑上不做。
- **加载画面图片缺了不显示坏图标**：`splash.png` 加载失败就把图片去掉；版本号没被导出脚本填上（还是 `__GAME_VERSION__`）就不显示。
  这两样只有用 `export_web.ps1` / `.sh` 导出才会有，**上传的 zip 一定要用脚本导出**。
- **App 里启动超时（2026-12-04，安卓 B 站 App）**：下载完一直「手机有点慢，正在启动……」然后超时，浏览器里正常。
  Godot 启动时要先打开 IndexedDB 放 `user://`，那边不回应 Godot 就永远等、不报错（本地模拟 IndexedDB 不回应，现象一模一样）。
  现在启动前先试开一次 IndexedDB，3 秒没成功就 `persistentPaths: []` 不用本地存档直接启动（结局照样同步云存档）。
  另外加了启动诊断（`window.gameBoot`）：启动失败 / 超时时，加载画面上列出走到了哪一步、报过什么错，让玩家截图。
- **加载**：wasm 编译失败（手机内存不够、流断了）会整块重下再编译一次，还不行就在加载界面报错；下完 12 秒还没启动写
  「手机有点慢，正在启动……」，60 秒报「启动超时」（照手册附录 N，`bilibili/shell.html`）。
- **音频缓冲**：网页上 `audio/driver/output_latency.web = 120`（毫秒），主线程卡一下背景音乐不会断。
  手册里《寻找伪人》用的是 200；这里是音游，打击音效会跟着晚，所以折中取 120。
  跳舞关的谱面时间按播放位置减掉输出延迟算，缓冲大小不影响判定。帧率也不锁 30（音游判定按帧走）。

## 体积

**Toy 默认最大 50MB**（《Toy 开发者 FAQ》）。超了要在发布平台【创作者设置】申请更大包体。

2026-12-03 把曲子和背景视频重新压过（原来 zip 约 77MB，pck 约 59MB）：
- 五首歌和 `cry.mp3`：192k / 256k → 112k（libmp3lame）。跳舞关是音游，压完逐首和原文件比过解码结果：
  长度一样、起点偏移 0 毫秒（原文件也是 ffmpeg + LAME 出的，同样带 Info 头），谱面时间不用改。
- 三段背景视频：Theora 重新编码，`-q:v 3`（Levitating 几乎是静止画面，用 `-q:v 4`，q3 关键帧会闪），
  分辨率、帧率不变；逐段比过画面，和原片逐帧对齐。25.4MB → 12.4MB。
- mp3 + ogv 合计 51.2MB → 27.3MB，pck 估计约 35MB，zip 估计约 53MB，**还是略超 50MB**。
- `可爱的小曲.wav` 源文件 24MB，但导入设置是 QOA 压缩，进包只有 3.4MB；谱面是对着它一毫秒一毫秒校的，没动。

zip 里另外约 20MB 是引擎：`index.wasm`（39.5MB，zip 里压到约 10MB，给没有 DecompressionStream 的老浏览器兜底）
和 `index.wasm.gz.bin`（10MB）。

复现命令（Windows 上装一个带 libtheora / libmp3lame 的 ffmpeg）：

```bash
ffmpeg -i 原.mp3 -map 0:a -map_metadata -1 -c:a libmp3lame -b:a 112k 新.mp3
ffmpeg -i 原.ogv -an -c:v libtheora -q:v 3 新.ogv
```
