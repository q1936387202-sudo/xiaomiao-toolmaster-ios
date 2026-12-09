# 复刻进度

对照原版 `com.xiaomiao.toolmaster`（1.3.7/38，222 个工具页 + 95 个聚合搜索页 + 9 个视频解析页 + 7 个 AI 页）。

## 已完成

- 应用骨架：底部三 Tab（工具 / 资源 / 我的）、深色主题、工具搜索与分类筛选
- 图片工具 9 个：压缩 / 格式转换 / 缩放裁剪 / 旋转翻转 / 滤镜调色 / 文字水印 / 九宫格切图 / 长图拼接 / 取色（全部本地算法，Dart `image` 包）
- 资源聚合：资源搜索（蓝奏云聚合，真实接口）、图集壁纸（堆糖 / 花瓣 / 必应，真实接口）、磁力工具、任意接口调试
- 文本工具 6 个：Base64 / 摩斯 / RC4 / MD5·SHA1·SHA256 / 文本替换 / 随机密码
- 生活工具 6 个：BMI / 工作日 / 单位换算 / 秒表 / 倒计时 / 随机数
- 影音：视频播放（AVPlayer，m3u8/mp4）、音乐播放（just_audio）
- 原版 222 个工具页清单（分类 + 检索），标注接入状态
- iOS 工程：Info.plist 已开 ATS 任意加载、文件共享、相册/相机权限
- 构建链路：GitHub Actions `macos-14` 直出未签名 IPA + mac 本地脚本

## 待接入

| 原版模块 | 现状 | 需要的活 |
|---|---|---|
| 网盘聚合搜索（10 源） | 脚本已随包 `assets/js/disk_search.js` | 引入 `flutter_js` + 实现 `api.httpGet/httpPost/httpRequest/urlEncode/log` 桥，或把 9 个 `searchXxx` 用 Dart 重写（兄弟盘含 AES 反爬） |
| 短视频/图集解析（9 页） | 接口已定位（1foo `video/parse`） | 参数名待从 dex 还原后接入 |
| AI 助手（7 页） | 接口已定位（`api.1foo.com/ai_agent`） | 会话/SSE 流式对接 |
| 视频处理（转 GIF、压缩、变速、合并） | 未做 | iOS 需 ffmpeg-kit（`ffmpeg_kit_flutter_new`），体积 +60 MB |
| 壁纸设置 / 悬浮窗护眼 / 应用管理 | 系统限制 | iOS 无对应能力，建议砍掉 |

## 验证状态

- `flutter analyze`：0 error / 0 warning
- `flutter test`：通过（应用可构建）
- 真机运行与签名：需 macOS（或走 Actions 产物），已写进 README
