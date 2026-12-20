# iFlow Music — Cover Flow 风格本地音乐播放器（iDroid 专用构建）

一款 **UIKit 原生**的 Cover Flow 3D 封面流音乐播放器，专为在 **一加 Ace 3 / iDroid v0.9** 里运行而设计：

- 经典 **Cover Flow 横滑翻页**（CATransform3D 3D 翻转 + 翻页吸附）
- **纯本地音乐**：从 iOS 文件 App 的「On My iPhone」导入，不联网、不上传
- 自动读取歌曲标题 / 歌手 / 专辑 / 内嵌封面
- 底部播放条：播放 / 暂停 / 上一首 / 下一首 / 循环模式 / 进度拖动
- 编译产物为 **未签名、未加密 IPA**——正好满足 iDroid「只能装未加密 IPA」的硬性要求

> **合规声明**：本项目是纯粹的本地音乐播放器框架，不含任何音乐内容、不接入任何在线曲库、不绕过任何版权保护。音乐由使用者自行从本机导入，请仅播放你有权使用的音频文件。

---

## 一、为什么这样设计（架构思路 → 选型 → 风险）

| 维度 | 决策 | 理由 |
|---|---|---|
| UI 框架 | **UIKit**（非 SwiftUI） | iDroid 的 ikernel 对 UIKit 兼容层最成熟；SwiftUI 依赖更多私有 framework，在 iDroid 里风险更高 |
| 播放引擎 | **AVAudioPlayer**（非 AVPlayer） | 本地文件播放更简单稳定，iDroid 上兼容性更好 |
| 工程生成 | **XcodeGen** | 避免手写易错的 `.xcodeproj`，改配置即可重新生成 |
| 签名方式 | **CODE_SIGNING_ALLOWED=NO** | iDroid 会在安装时对未签名包做 ad-hoc 签名；加密 IPA（App Store 那种）iDroid 装不了 |

**必须知道的风险（iDroid 是实验项目）**：
- iDroid v0.9 能装「未加密 IPA」≠ 一定能流畅运行。第三方 App 的可用度看具体 framework 依赖，本 App 已尽量只用 UIKit/AVFoundation 等基础库来降低风险。
- App 依赖文件选择器读取音乐；iDroid v0.9 已打通双向文件互通（安卓分享菜单「发送到 iOS」→ On My iPhone），这条链路是本 App 导入音乐的前提。
- 若 iDroid 后续版本改变了框架兼容行为，本 App 可能需要适配。**首次运行建议用几首测试音乐验证**。

---

## 二、编译出 IPA（三条路，任选其一）

### ⚠️ 硬约束先说清
iOS App **只能在 macOS + Xcode 上编译**。当前交付给你的是完整源码，**不是**现成 IPA。要拿到 IPA，必须走下面三条之一：

### 路径 A：GitHub Actions 云端编译（推荐，无需 Mac）
仓库已配好 `.github/workflows/build.yml`，用 GitHub 的 macOS 机器自动编译并产出未加密 IPA：

1. 把本目录推送到你的 GitHub 仓库（新仓库即可）
2. 进入仓库 → **Actions** 标签 → 找到 `Build iFlowMusic` → 点 **Run workflow**
3. 等待编译完成（约 3–5 分钟），在本次运行的 **Artifacts** 里下载 `iFlowMusic-unsigned-ipa`
4. 解压得到 `iFlowMusic-unsigned.ipa` → 按第三节装进 iDroid

### 路径 B：本地 Mac + Xcode 编译
```bash
# 1. 安装 XcodeGen（https://github.com/yonaskolb/XcodeGen）
brew install xcodegen

# 2. 生成工程
cd iFlowMusic
xcodegen generate --spec project.yml

# 3. 编译（未签名）
xcodebuild -project iFlowMusic.xcodeproj -scheme iFlowMusic \
  -configuration Release -sdk iphoneos -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build

# 4. 打包 IPA
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/iFlowMusic.app Payload/
zip -qry iFlowMusic-unsigned.ipa Payload
```

### 路径 C：让我帮你用云端编译
如果你没有 GitHub 账号，可以把仓库地址发我、或授权后我帮你触发编译，产出 IPA 后发你。

---

## 三、把 IPA 装进 iDroid（一加 Ace 3）

1. 把 `iFlowMusic-unsigned.ipa` 传到手机本地
2. 回到安卓桌面 → **长按 iDroid 图标 → 设置 → 安装 IPA** → 选中该 IPA
   - 或在文件管理器里长按 IPA → 分享 → **用 iDroid 打开 / Install in iOS**
3. 回到 iDroid 的 iOS 主屏幕，最后一页出现 **iFlow Music** 图标
4. 打开 App → 右上角「导入音乐」→ 从「On My iPhone」选择你的 mp3/m4a → 导入

**先把音乐送进 iDroid（v0.9 新增的双向文件互通）**：
- 安卓文件管理器选中音乐文件 → 分享 → **「发送到 iOS」** → 文件进到 iOS 的 `On My iPhone → From Android`
- 再在 App 里导入这些文件即可

**常见问题**：
- 装不上 / 提示加密 → 说明 IPA 是加密的，必须用本工程编译的未签名包
- 打开闪退 → iDroid 版本兼容问题，确认是 v0.9+，并在开发者选项里确认「停止限制子进程」已开、电池优化已关
- 没声音 → 确认 iDroid 设置里音频正常；App 已配置后台播放

---

## 四、工程结构

```
iFlowMusic/
├── project.yml                       # XcodeGen 工程定义（含未签名配置）
├── .github/workflows/build.yml       # 云端编译未加密 IPA
└── iFlowMusic/
    ├── AppDelegate.swift             # 入口 + 音频会话
    ├── SceneDelegate.swift           # 场景
    ├── Models/Song.swift             # 歌曲模型
    ├── Library/MusicLibrary.swift    # 导入 + 元数据/封面 + 持久化
    ├── Player/PlayerManager.swift    # AVAudioPlayer 播放控制
    ├── CoverFlow/
    │   ├── CoverFlowLayout.swift     # 3D 翻转布局核心
    │   └── CoverCell.swift           # 封面卡片
    └── Views/
        ├── RootViewController.swift  # 主界面
        └── MiniPlayerView.swift      # 播放控制条
```

---

## 五、已做的静态校验

- Swift 文件括号 / 结构平衡检查通过
- 逐文件复核了 UIKit / AVFoundation API 用法与 import 完整性
- 由于沙箱是 Linux、无 Xcode，**未能做真实 Xcode 编译**——这是当前环境的客观限制，请以云端/Mac 编译结果为准

编译或运行中遇到任何报错，把日志发我，我按实际报错逐条修。
