# 小喵工具大师 · iOS 复刻版（Flutter）

原版为纯原生 Android 应用（`com.xiaomiao.toolmaster` 1.3.7/38，72.7 MB，8 个 dex，355 个 Activity，仅 arm64-v8a）。
iOS 无法执行 dex/so，所以本工程是**按原版功能与接口重写**的 Flutter 客户端，而不是“格式转换”。

## 已实现（可直接跑）

| 模块 | 功能 |
|---|---|
| 图片 9 件套 | 压缩、格式转换（jpg/png/bmp/tga）、缩放裁剪、旋转翻转、滤镜调色、文字水印、九宫格切图、长图拼接、图片取色 |
| 资源聚合 | 资源搜索（原版 ZhuyunsoSearchV2 同源接口，蓝奏云聚合）、图集/壁纸（堆糖·花瓣·必应）、磁力解析、任意接口调试 |
| 文本 | Base64、摩斯电码、RC4、MD5/SHA1/SHA256、文本替换、随机密码 |
| 生活 | BMI、工作日计算、单位换算、秒表、倒计时、随机数 |
| 影音 | 视频播放（AVPlayer，支持 m3u8/mp4）、音乐播放（just_audio） |
| 其他 | 原版 222 个工具清单浏览与检索（逐个接入中） |

## 构建

需要 macOS + Xcode（iOS 构建的硬性前提）：

```bash
flutter pub get
flutter build ios --release --no-codesign
cd build/ios/iphoneos
mkdir -p Payload && cp -R Runner.app Payload/
zip -qr xiaomiao_unsigned.ipa Payload
```

没有 Mac 就用仓库里的 `.github/workflows/ios-unsigned.yml`：推上去后到 Actions 下载 `xiaomiao_unsigned.ipa`。

## 自签安装（Sideloadly / AltStore）

1. iPhone 用数据线连电脑，Sideloadly 选择 `xiaomiao_unsigned.ipa`；
2. Apple ID 填自己的（免费账号 7 天有效期，付费开发者 1 年）；
3. 安装后到 设置 → 通用 → VPN与设备管理 里信任开发者；
4. iOS 16+ 需在 设置 → 隐私与安全性 → 开发者模式 打开。

## 与原版的关系

- 接口清单：`docs/endpoints.json`（从原版 dex 字符串表提取，403 条可用 URL）；
- 网盘聚合脚本：`assets/js/disk_search.js`（原版服务端下发的 RhinoSearchEngine 脚本，10 个网盘源；接入需 JS 引擎，见下）；
- 222 个工具页清单：`lib/data/original_tools.dart`。

### 网盘聚合搜索的接法

原版把一个 34 KB 的 JS 脚本下载到本地，用 Rhino 引擎执行，脚本里通过 `api.httpGet / api.httpPost / api.httpRequest` 发真实请求。
移植到 iOS 有两条路：

1. 引入 `flutter_js`（QuickJS，iOS 可用），把 `assets/js/disk_search.js` 传给引擎，并实现同样的 `api` 桥接（httpGet/httpPost/httpRequest/urlEncode/log），然后调用脚本里的 `search(keyword, page, channel)`；
2. 或者把 9 个 `searchXxx` 函数用 Dart 重写（有一定解析工作量，脚本里含 HTML 正则与 AES 反爬）。

当前版本先用同源可用的 JSON 接口（资源搜索）打通链路。
