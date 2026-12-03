# Toy JS SDK 接口清单

从 `https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js`（2026-12 版本）里读出来的。官方文档要登录才能看，以官方文档为准。
加载：`<script src="https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js" async></script>`，加载完是 `window.toy`。
所有方法都返回 Promise，失败时抛 `ToyError`，`err.type` 是下面这些之一：
`unsupported`、`invalid_param`、`not_logged_in`、`no_permission`、`not_found`、`age_restricted`、`timeout`、`network_error`、`http_error`、`user_denied`、`user_cancelled`、`jsb_error`、`unknown`。

## 能力探测
- `toy.getAbilities()` → `{ abilities: string[] }`。网页端固定是：navigate、getQrCode、getUserProfile、reportAction、云存档三件套、共享存档三件套、getAuthorProfile、getAuthorVideos、getAuthorVideoRange、getAuthorRelation、getVideoUserActions、submitScore、getRankList、getMyRank、requestCamera、requestMicrophone、stopMedia、checkInputSafety、getChargeUnlock、openChargePanel、getAnnualReport。App 里由客户端返回，还会多出容器、分享、存相册这些。

## 用户与作者
- `getUserProfile()` → `{ avatar, nickname, toyOpenId? }`。手机浏览器（非 App）不支持。
- `getAuthorProfile()`：上传者资料。
- `getAuthorRelation()` → `{ status: 'ok', data: { isFollowing } }`；手机浏览器返回 `{ status: 'unsupported' }`。只查得到「当前用户有没有关注这个 Toy 的上传者」。
- `getVideoUserActions({ videos: [{ bvid } | { aid }] })`（1–50 个，bvid 必须是合法 BV 号）→ `{ items: [{ status, liked, coinCount, favorited, ... }] }`。
- `getAuthorVideos({ videos })`、`getAuthorVideoRange({ ... })`（时间跨度不超过 366 天）：上传者的视频数据。
- `getChargeUnlock({ minPrice })`（单位：分）→ `{ status: 'ok', data: { unlocked } }` 或 `{ status: 'unauthorized'|'denied'|'unsupported'|'unavailable'|... }`；只查包月充电。`openChargePanel({ minPrice })` 拉起充电面板。`onChargeUnlockChange(cb)` 监听变化。
- `getAnnualReport({ edition: '2026' })`。

## 跳转
- `navigate({ type, id, extra? })`，必须在用户手势里调用。type 和生成的链接：
  - `video` → www.bilibili.com/video/{id}
  - `space` → space.bilibili.com/{id}
  - `search` → search.bilibili.com/all?keyword={id}
  - `opus` → www.bilibili.com/opus/{id}（动态 / 图文，可以带投票）
  - `tribee` → www.bilibili.com/bubble/home/{id}（小站）
  - `toy` → www.bilibili.com/toy/{id}/index.html（id 是 slug）
  - `topic` → www.bilibili.com/v/topic/detail?topic_id={id}
  - `shop` / `creative` / `item`：商业跳转，只能跳到 mall.bilibili.com，需要新版宿主页。
  - 也可以直接传数字 type：video 1、space 2、search 3、opus 4、tribee 5、toy 6、topic 7、shop 8、creative 9、item 10。
  - 网页端：在 Toy 宿主页（iframe）里由宿主跳；不在宿主里就 `window.open` 新标签。
- `getQrCode({ path?: 'index.html', size?: 320 })`（size 80–1024）：这个 Toy 的二维码。
- `closeBrowser()`（只有 App）。

## 存储
- 云存档：`getCloudStorage(keys[])`、`setCloudStorage({ key: value })`、`removeCloudStorage(keys[])`。key 只能是 `^[a-zA-Z0-9_-]{1,128}$`，不能以 `__` 开头；value 存字符串（对象先 JSON.stringify）。每个用户一份，多端同步。整个 Toy 限流约 50 QPS。
- 共享存档（同一玩家、多个 Toy 之间）：`getSharedStorage(storageId, keys)`、`setSharedStorage(storageId, items)`、`removeSharedStorage(storageId, keys)`。storageId 格式 `st_` 加 16 位小写字母数字，在发布平台「共享存档」里创建，再授权给合作作者。
- 不支持跨用户 KV（大家一起读写的数据）。

## 排行榜
- `submitScore({ board?: 1..5, score })`，score 是 [-2^24, 2^24-1] 内的整数（Float32 能精确表示的范围）。
- `getRankList({ board?, ... })`、`getMyRank({ board?, ... })`。
- 最多 5 个榜；在管理端移除一个用户，会同时清掉他在所有榜上的记录。

## 容器（只有 App，需要 9.9.0 以上）
- `setContainerMode({ orientation?: 'auto'|'landscape'|'portrait', immersive?: boolean })`，只接受这两个字段。
- `getContainerState()` → `{ deviceType: 'phone'|'tablet'|'desktop'|'unknown', viewport: { width, height }, orientation: 'portrait'|'landscape', immersive, safeArea: { top, right, bottom, left } }`。
- `onContainerChange(cb)`：cb 收到同样结构，另加 `changedFields`。全屏横屏后画面变小时，在这里重新算缩放（可以延时再试一次兜底）。
- `onPageClose(cb)`、播放器相关：`getPlayerState` / `setPlayerState` / `onPlayerChange`（字段 position、duration、playing、muted、rate）。

## 媒体与分享
- `requestCamera({ facingMode })`、`requestMicrophone()`（不带参数）、`stopMedia(...)`：都要用户手势，不支持超广角。
- `saveImageToAlbum({ base64Data | url, ... })`：base64 不超过 5MB。`saveMediaToAlbum(...)`。
- `share(...)`、`sharePicture(...)`：只有 App。

## 其他
- `checkInputSafety({ text, scene? })`：自由输入文字的内容安全审核，有输入框就必须接。
- `reportAction({ userEventId })`：上报用户行为，userEventId 格式 `^[a-zA-Z0-9_-]{1,128}$`。
