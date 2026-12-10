# 复刻保真度清单（自动生成）

统计口径：`lib/engine/resolver.dart` 里 222 个原版工具页的落点。

| 实现方式 | 数量 | 保真度 |
|---|---|---|
| 图集（堆糖/花瓣/必应/百度 真实抓取，含详情、保存、分页） | 38 | 高（数据真实，UI 按 iOS 习惯重排） |
| 网页兜底（内置 WKWebView + 预置搜索） | 35 | 低：能用但不是原版那套页面逻辑 |
| iOS 不支持（明示原因 + 替代方案） | 39 | 无（系统能力缺失） |
| 图片引擎（压缩/转换/裁剪/旋转/滤镜/水印/九宫格/圆角/隐写/增强） | 17 | 中高（算法真实，交互简化） |
| 本地存储（记账/待办/习惯/倒数日/收藏/经期/记分板） | 15 | 中（功能对，缺原版云端同步） |
| 本地数据集（情话/语录/脑筋急转弯/星座/垃圾分类…） | 14 | 中（内容为内置样本，非原版全量） |
| 表单计算（BMI/油耗/工时/心率/血型/黄历…） | 9 | 中高 |
| 滚动字幕 LED | 7 | 中 |
| 资源搜索（蓝奏云聚合，原版同源接口） | 6 | 高 |
| 热榜（百度实时） | 5 | 高 |
| 文本引擎（Base64/摩斯/RC4/哈希/替换/统计） | 4 | 高 |
| 倒计时/计时 | 4 | 高 |
| 天气（open-meteo） | 3 | 高 |
| 随机/双色球/转盘 | 3 | 高 |
| 画板 / 单位换算 / 设备信息 / 全部工具入口 | 各 2 | 中高 |
| IP（ip-api）/ 汇率（frankfurter）/ BMI / 工作日 / 秒表 / 播放器 / 拼接 / 取色 | 各 1 | 高 |

## 仍是「网页兜底」的 35 个（下一步要 1:1 重写的）

IdiomDictionary, Translation, Abbreviation, NameXy, WebCode, PostalCode, College, TodaysGoldPrice,
OilPrice, CarPriceQuery, TrainTicket, Stock, BoxOfficeRankings, Browser, GameBrowser, VideoParseBrowser,
Search, AppSearch, GameSearch, Ruozhiba, WechatArticleParser, MusicSearch, CloudMusicParse,
QishuiMusicParse, MovieSearch, MovieDetails, VipVideo, ShortVideo, ShortVideoTest, M3u8ToMp4, Iptv,
RumorRefutation, Cookbook, CityTravelRoutes, TrademarkRegistration

其中影视/音乐/短视频解析这 8 个，需要还原原版 `com.all.inclusive` 里的解析参数（正在用 jadx 反编译
`ShortVideoActivity / MusicSearchActivity / MovieSearchActivity` 拿真实接口与签名）。

## iOS 物理上做不到的 39 个

- 视频/音频转码 14 个（依赖原版 ffmpeg 原生库）
- 悬浮窗护眼、应用管理/详情/APK、模拟来电/微信/通知、抓包、屏幕坏点、手机主页、相册自拍直出
- 传感器类：指南针、水平仪、量角器、尺子、金属探测、反偷拍
- 音频类：分贝仪、钢琴、随机语音、唱歌
