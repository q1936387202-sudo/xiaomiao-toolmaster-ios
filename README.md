# 小喵工具大师 · iOS 复刻版（Flutter）

原版是纯原生 Android 应用（`com.xiaomiao.toolmaster` 1.3.7/38，72.7 MB，8 个 dex，355 个 Activity，仅 arm64-v8a）。
iOS 不能执行 dex/so，所以本工程是**按原版功能与接口重写**的 Flutter 客户端。

仓库：https://github.com/q1936387202-sudo/xiaomiao-toolmaster-ios
构建产物：Actions → `build-ios-unsigned` → 工件 `xiaomiao-unsigned-ipa`（`xiaomiao_unsigned.ipa`，约 9.3 MB，未签名）

## 已实现

| 模块 | 功能 |
|---|---|
| 图片 9 件套 | 压缩、格式转换（jpg/png/bmp/tga）、缩放裁剪、旋转翻转、滤镜调色、文字水印、九宫格切图、长图拼接、图片取色 |
| 资源聚合 | 资源搜索（原版 ZhuyunsoSearchV2 同源接口，蓝奏云聚合）、图集/壁纸（堆糖·花瓣·必应）、磁力解析、任意接口调试 |
| 文本 | Base64、摩斯电码、RC4、MD5/SHA1/SHA256、文本替换、随机密码 |
| 生活 | BMI、工作日计算、单位换算、秒表、倒计时、随机数 |
| 影音 | 视频播放（AVPlayer，m3u8/mp4）、音乐播放（just_audio） |
| 其他 | 原版 222 个工具清单浏览与检索（逐个接入中） |

## 构建（两种方式）

### 1. GitHub Actions 云端（无需 Mac，已验证可用）

```
Actions → build-ios-unsigned → Run workflow
```

要点：runner 必须是 **`macos-26`**。实测本账号下 `macos-14` / `macos-13` / `macos-latest` 会一直 queued 或被判为不支持的配置，`macos-26` 秒级启动。

### 2. 本地 Mac

```bash
flutter pub get
flutter build ios --release --no-codesign
bash tool/build_ipa.sh     # 打包成 build/ios/iphoneos/xiaomiao_unsigned.ipa
```

## 自签安装（Sideloadly）

1. iPhone 数据线连电脑，打开 Sideloadly；
2. IPA 选 `xiaomiao_unsigned.ipa`，Apple ID 填自己的（免费账号 7 天，付费开发者 1 年）；
3. 点 Start，输入 Apple ID 密码（Apple 会发二次验证码）；
4. iPhone 上：设置 → 通用 → VPN与设备管理 → 信任该开发者；
5. iOS 16+ 还要：设置 → 隐私与安全性 → 开发者模式 → 打开并重启。

App 输出文件在「文件」App → 我的 iPhone → xiaomiao_ios → xiaomiao_out（Info.plist 已开 UIFileSharingEnabled）。

## 与原版的关系

- 接口清单：`docs/endpoints.json`（从原版 dex 字符串表提取，403 条候选 URL，含实测状态）
- 网盘聚合脚本：`assets/js/disk_search.js`（原版服务端下发的 RhinoSearchEngine 脚本，10 个网盘源）
- 222 个工具页清单：`lib/data/original_tools.dart`
- 进度对照：`docs/PROGRESS.md`

### 网盘聚合搜索怎么接回

原版把一个 34 KB 的 JS 脚本下载到本地，用 Rhino 执行，脚本里通过 `api.httpGet / api.httpPost / api.httpRequest / api.urlEncode / api.log` 发真实请求。两条路：

1. 引入 `flutter_js`（QuickJS，iOS 可用），把 `assets/js/disk_search.js` 喂给引擎并实现同名 `api` 桥，然后调用脚本里的 `search(keyword, page, channel)`；
2. 或把 9 个 `searchXxx` 用 Dart 重写（兄弟盘含 AES-CBC 反爬，需 pointycastle）。

当前版本先用同源可用的 JSON 接口（资源搜索）打通链路。

## 注意

- 该仓库为 **public**：本账号免费版在 public 仓库才拿到不限量的标准 runner 与 macOS 额度；构建完可以改回 private（Settings → General → Danger Zone）。
- 只在个人设备自签使用，不要走 App Store 审核（资源聚合/网盘解析类模块过不了）。
