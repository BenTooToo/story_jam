---
name: bilibili-toy
description: 开发、改造、发布 B 站 Toy（哔哩哔哩网页互动内容 / 小游戏）时使用：Toy 平台规则与合规红线、Toy JS SDK 接口（关注检测、三连、云存档、排行榜、跳转、横竖屏）、手机 / 电脑自适应操作、Godot Web 导出接 SDK 的写法。用户提到 B 站 Toy、bilibili toy、toy-sdk、上传 Toy、关注检测、Toy 合规时触发。
---

# B 站 Toy 开发

资料来源（2026-12 整理，规则会变，拿不准就让用户去看原文）：
- 官方《Toy开发者FAQ》：https://www.bilibili.com/opus/1241171666570051585 （公开，可直接读；接口 `api.bilibili.com/x/polymer/web-dynamic/v1/opus/detail?id=1241171666570051585` 返回正文 JSON）
- SDK 脚本：`https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js`（公开，加载后是 `window.toy`）。接口清单见同目录 `sdk-reference.md`，是从这份脚本里读出来的。
- 正式 SDK 文档 https://www.bilibili.com/toy/publish/sdk 和用户协议 https://www.bilibili.com/toy/publish/agreement 要登录有 Toy 权限的账号才能看，读不到就说读不到，别编。

## 一、动手前先过一遍合规红线（违反会限流或下架）

1. **不能用关注 / 点赞 / 三连 / 充电锁基础功能。** 协议原话：「不得以锁死基础功能为条件提供附加体验，基础功能应保持可用」。Toy 里必须有不做任何互动也能玩到的内容。
   - 可以：关注引导卡片（能跳过）、关注后给额外奖励（皮肤、彩蛋、复活、强化）、感谢语随关注状态变化。
   - 不推荐：主线流程上强制关注。FAQ 建议把关注引导放在复活、强化、拿新武器这些环节。
   - 用户要「不关注不能玩」时，先告诉他这条规定，再给能跳过的引导方案，别直接照做。
   - 前端校验（关注、充电）都可能被破解，只适合做附加玩法或精神奖励。
2. **不得放置广告、不得跳转站外。** 能跳的：自己的 B 站主页、视频、动态（opus）、别的 Toy、话题、小站、搜索；`wiki.biligame.com` 这类能蓝链的站内域名也行。不能跳的：爱发电、收款码、第三方登录（QQ、TapTap 等）。「推荐作者的其他 Toy」写成站内作品互推，不要做成广告位。
3. **不得常驻式引导干扰体验**：关注卡片一次打开最多弹一次，别做成一直挂在屏幕上的横幅。
4. **不能有 UGC**：不能让用户自建昵称 / 头像（要用 SDK 拿或系统随机，可以给预置昵称选）；自由输入框要接内容安全审核（SDK `checkInputSafety`）；不能做聊天室、画板上传。
5. 不能用 iframe 嵌外部网页（B 站播放器 iframe `player.bilibili.com` 可以）。不建议用 b23 短链（大约一年失效）。素材和 BGM 要版权合规。
6. 未成年人：分类选「游戏」后未成年人自动玩不了。

## 二、包体与发布

- 总包 ≤ 50MB（更大的在【发布平台 - 创作者设置】单独申请）；入口 `index.html` ≤ 1MB；zip 根目录必须直接有 `index.html`。
- 只发布白名单后缀的文件；Unity 包黑屏多半是开了压缩或带了 .mp4。Toy 的 CDN 对 .wasm 不压缩，可以自己 gzip 成别的后缀、在浏览器里用 `DecompressionStream` 解（例子见 `bilibili/shell.html`）。
- 可见性：所有人可见 / 链接访问 / 密码访问，三种可以互相切换。测试就用「链接访问」加小号。只有公开的 Toy 会进 Toy 广场。
- 一个 Toy 可以绑定多个本人视频，一个视频只能绑一个 Toy。不绑视频就拿不到视频流量。
- 审核一般 10 分钟内。改动攒到一起再更新，减少审核次数。
- Safari 上传会卡在预览页，用 Chrome。

## 三、运行环境差异

| 环境 | UA / 判断 | 能力 |
|---|---|---|
| B 站 App | `/BiliApp/i`（鸿蒙 `/BiliHarmony/i`） | 全部 SDK；Toy 下方有点赞、评论、关注栏（沉浸模式下评论栏会隐藏） |
| 手机浏览器 | 非 App 且 `/Android\|iPhone\|iPad\|iPod\|Mobile/` | 关注、三连、用户信息都返回 `unsupported` |
| 电脑浏览器 | 其他 | 关注、三连、用户信息能用；`setContainerMode` / `getContainerState` / `share` / 存相册不支持 |

- 鸿蒙版能进 Toy，但不支持点赞、评论。
- 浏览量只统计 App 内已登录用户的访问。
- 横竖屏 / 沉浸：`toy.setContainerMode({ orientation: 'auto'|'landscape'|'portrait', immersive: bool })`，需要 App 9.9.0 以上。旧版 App 只能靠玩家自己转手机，所以页面本身要能跟着旋转自适应。沉浸模式下别把按钮放在顶部安全区（`getContainerState().safeArea`）。

## 四、同一个 HTML 自动适配手机 / 电脑

可以做到，而且应该这样做：一份包，运行时判断设备再选操作方式。
- 判断设备：`/Android|iPhone|iPad|iPod|Mobi/i.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1)`（后一半是 iPadOS），或者 `matchMedia('(pointer: coarse)')`。App 内也可以用 SDK 的 `getContainerState().deviceType`（`phone`/`tablet`/`desktop`）。
- 更稳的做法是「第一次摸到屏幕就切到触屏模式」：有的电脑也带触屏。
- 触屏模式：屏幕上画虚拟按键，按下去合成对应的键盘事件，原来读键盘的逻辑一行不用改；点屏幕转成鼠标点击，但按在虚拟键上的触摸不要再转成点击。
- 不同机型按键位置很难一次调好，可以在设置里让玩家自己挪按键。
- 竖屏时提示一次「建议横屏」，点一下就收起，不要强制。

## 五、SDK 用法要点

完整清单和返回值见 `sdk-reference.md`。最常用的几个：

```js
// 关注了这个 Toy 的上传者没有（只查得到上传者本人，查不到合作作者）
const r = await toy.getAuthorRelation();        // { status: 'ok', data: { isFollowing } } | { status: 'unsupported' }
// 对某些视频三连了没（视频必须是上传者本人的，最多 50 个）
const a = await toy.getVideoUserActions({ videos: [{ bvid: 'BV1...' }] });
// a.items[i] = { status, liked, coinCount, favorited }
// 跳转（必须在用户点击里调用）；type: video | space | search | opus | tribee | toy | topic
await toy.navigate({ type: 'space', id: '1876827674' });
await toy.navigate({ type: 'toy', id: '<另一个 Toy 的 slug>' });   // -> /toy/<slug>/index.html
await toy.navigate({ type: 'opus', id: '<动态 id>' });              // 带投票的动态
// 云存档：key 只能是 [a-zA-Z0-9_-]{1,128}，不能以 __ 开头；整 Toy 共享约 50 QPS
await toy.setCloudStorage({ my_save: JSON.stringify(data) });
const got = await toy.getCloudStorage(['my_save']);
// 排行榜：board 1~5，score 是 ±2^24 内的整数
await toy.submitScore({ board: 1, score: 1234 });
```

- **SDK 没有的能力**：一键关注（只能跳主页，或者让玩家点 App 底下栏里的关注）、发评论 / 读评论、读 B 站投票结果、跨用户共享数据（排行榜除外）、站外跳转、定位、陀螺仪、支付（只能查包月充电 `getChargeUnlock`、拉起充电面板 `openChargePanel`）。
- **投票 / 评论区互动的可行做法**：在 B 站发一条带「投票」组件的动态，Toy 里放一个入口 `navigate({type:'opus', id})`，玩家在动态里投，结果也在那里看；或者提示「在下面评论区说说你的选择」（App 里 Toy 下方本来就有评论栏，所以别开沉浸模式把它藏起来）。想在 Toy 里统计票数，只能自建后端（要先申请后端权限），或者拿排行榜凑：每个选项一个 board。
- 所有调用都可能 reject（没登录、不在 App、限流），一律 `.catch()`，界面上要有「加载中」状态，别默认请求马上完成。
- SDK 异步加载，要等 `window.toy` 出现再调；不在 B 站环境时调用会 reject 成 `unsupported`，正常降级就行。
- 云存档写入要节流：本地缓存，只在关键节点写；合并完云端数据之前不要写，免得一份空存档把云端的覆盖掉。

## 六、Godot（Web 导出）接 SDK

GDScript 等不了 JS 的 Promise。做法是在自定义 HTML 壳里放一个桥：按名字跑 SDK 调用、把结果存起来，Godot 每帧去取。本仓库的实现可以直接抄：
- `bilibili/shell.html`：`window.gameToy.run(key, fn)` / `gameToy.get(key)`；加载 SDK、`setContainerMode`、wasm gzip 流式解压、启动失败兜底、`window.gamePhone` 设备判断、「流畅画质」改写 `devicePixelRatio`。
- `Stories/Shared/Web/toy.gd`（autoload `Toy`）：`call_toy(key, js_body, done)`、`open_bilibili(type, id, url)`（App 里用 `toy.navigate`，别的地方 `window.open` 新标签）、关注 / 三连状态。
- `Stories/Shared/Touch/touch_pad.gd`（autoload `TouchPad`）：触屏虚拟按键，合成键盘事件；`project.godot` 里关掉 `pointing/emulate_mouse_from_touch`，由它转发点击。
- `Stories/Shared/Web/save_data.gd`：本地加云存档合并。
- `Stories/Shared/Web/thanks_card.gd`：开局 / 第二条线前 / 片尾的关注卡片（都能跳过）、投票入口、作者其他作品。
- FAQ 说 Godot 4.x 的 Web 包要整个下载完才能启动，所以包体和加载提示要特别注意。长音频改成流式播放，不然手机 App 会因为内存闪退。

## 七、做完自查

- [ ] 不关注、不三连、不登录，也能从头玩到尾？
- [ ] 有没有站外链接、广告、第三方登录、收款码、b23 短链？
- [ ] 关注引导能跳过，而且不是一直挂在屏幕上？
- [ ] 有没有自由输入？有的话接了 `checkInputSafety` 吗？
- [ ] zip 根目录有 index.html，index.html ≤ 1MB，总包 ≤ 50MB？
- [ ] App 外（手机浏览器、电脑）SDK 报错时都正常降级了吗？
- [ ] 手机竖屏、横屏、电脑键鼠都能操作？
