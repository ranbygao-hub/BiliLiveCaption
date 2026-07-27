# B站实时字幕（Safari）

一个面向 macOS Safari 的实时字幕原型：伴随应用只捕获 **Safari 进程的音频**，用 macOS `Speech` 框架识别，再由 Safari Web Extension 把结果叠加到 Bilibili 播放器上。

## 为什么需要伴随应用

Safari Web Extension 没有稳定的 `tabCapture` 能力，而 Bilibili 视频音轨通常来自跨域 CDN，内容脚本也不能可靠地通过 Web Audio 读取。因此本项目使用 Apple 的 `ScreenCaptureKit` 捕获 Safari 应用音频。系统会把这项权限归类为“屏幕与系统音频录制”，但本项目不会保存或处理画面帧。

音频与字幕不会发送给本项目自建服务器或第三方 API；当当前语言支持设备端识别时，代码会强制使用设备端识别。不支持设备端识别的语言可能由 macOS Speech 服务联机处理。

## 系统要求

- macOS 14 或更高版本
- Safari 17 或更高版本
- Xcode 16 或更高版本
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)（用于从 `project.yml` 生成 Xcode 工程）
- 一个能启用 App Groups 的 Apple Developer Team（本机开发签名即可测试；发布需 Apple Developer Program）

## 构建与安装

1. 安装 Xcode 并首次启动，让它完成组件安装。
2. 安装 XcodeGen：`brew install xcodegen`。
3. 把 `project.yml` 中 `BLC_BUNDLE_ID_PREFIX: com.example` 改成你的反向域名，例如 `com.yourname`。
4. 在项目根目录运行：

   ```bash
   xcodegen generate
   open BiliLiveCaption.xcodeproj
   ```

5. 在 Xcode 中分别选择 `BiliLiveCaption` 和 `BiliLiveCaptionExtension` target，在 **Signing & Capabilities** 中选择同一个 Team。
6. 确认两个 target 的 App Groups 都是 `group.<你的前缀>.BiliLiveCaption`。若 Xcode 尚未创建它，点击 `+` 创建并同时勾选。
7. 运行 `BiliLiveCaption` scheme。
8. 在应用里点击“打开 Safari 扩展设置”，启用“B站实时字幕扩展”，并允许访问 `bilibili.com`。
9. 用 Safari 打开 Bilibili 视频，回到伴随应用点击“开始识别 Safari 音频”。首次运行按提示授予：
   - 系统设置 → 隐私与安全性 → 屏幕与系统音频录制
   - 系统设置 → 隐私与安全性 → 语音识别

macOS 首次授予屏幕录制权限后通常需要重启伴随应用。

## 使用方式

- 播放 Bilibili 视频后，字幕会显示在页面底部；网页全屏时字幕层会自动移动到全屏元素内。
- 点击 Safari 工具栏中的扩展图标，可以开关字幕层并调节字号。
- 默认语言是普通话，可在伴随应用停止识别后切换到粤语、英语或日语。

## 验证

运行：

```bash
./scripts/check.sh
```

脚本会检查 plist、JavaScript 语法和字幕逻辑测试；检测到 Xcode/XcodeGen 时还会生成工程并执行无签名 Debug 构建。

## 当前限制

- `ScreenCaptureKit` 会捕获所选显示器上 Safari 的全部应用音频；同时播放多个 Safari 标签页时，声音会混在一起识别。
- Speech 的准确率取决于视频音质、背景音乐和当前语言包；首次使用某些语言可能需要系统下载资源。
- 字幕是低延迟的部分识别结果，通常会有约 1–3 秒延迟，并会随着上下文修正。
- 当前版本仅支持 macOS Safari，不支持 iPhone/iPad Safari，因为移动端扩展无法持续捕获其他应用的系统音频。

## 目录结构

```text
App/                    macOS 伴随应用、音频捕获和语音识别
Extension/              Safari Web Extension 原生消息桥
Extension/Resources/    manifest、字幕层、弹窗
Shared/                 App Group 配置
tests/                  JavaScript 单元测试
```
