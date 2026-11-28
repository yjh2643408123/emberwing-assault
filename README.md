# 烬翼突击

**Emberwing Assault**

2187 年，轨道都市「澄湾」被暮蚀舰队封锁。你驾驶试验机 **XF-7「烬翼」**，沿云海航道强行突破，并在星屑带追击残骸旗舰。这是一款原创的竖屏飞行射击游戏：自动开火、手指拖动、武器升级、僚机、轰炸与多阶段 Boss。

**原创声明：** 本作不复制、不使用腾讯《雷霆战机》的名称、标志、角色、机体、音乐、音效或任何素材。标题「烬翼突击 / Emberwing Assault」、机体、敌机、Boss、剧情名称、程序绘制的美术、着色器与程序合成的音频都是原创。玩法节奏仅参考公开的纵版飞行射击习惯（自动射击、拖动走位、分级火力、炸弹、分阶段 Boss）。

## 怎么玩

用 **Godot 4.7.2** 打开本目录的 `project.godot`，按 **F5** 运行。主场景是标题画面。

| 操作 | 触屏 | 键盘 / 鼠标 |
| --- | --- | --- |
| 移动 | 在任意位置按住拖动。机体落在指尖上方，避免被手指挡住 | `WASD` 或方向键；按住鼠标拖动 |
| 主炮 | 自动射击 | 自动射击 |
| 烬核轰炸 | 右下角「烬核」按钮 | `空格` / `Z` / `J` |
| 暂停 | 右上角按钮，或系统返回键 | `Esc` / `P` |

关卡：

- **云海航道**：黄昏云层下的都市灯海，旗舰「晦明 · 蚀冠」
- **星屑带**：轨道坟场，旗舰「碎星骸」

武装从双炮升到五向、侧翼、追踪导弹、双僚机，满级附加短促的贯星激光。拾取光幕可短暂无敌，烬核会清掉敌弹并重创全场。装甲归零损失一条命，并降低一级武装。连击在连续击坠时提高得分。

调试快捷键（正式游玩可忽略）：`F6` 武装 +1，`F7` 烬核 +1，`F8` 直接进入 Boss。

浏览器预览需要通过本地网页服务器打开导出的 `build/web/index.html`（不要用 `file://`）。例如：

```bash
python3 -m http.server 8741 --directory build/web
```

然后访问 `http://127.0.0.1:8741/`。

## 导出 Android APK

引擎版本：**Godot 4.7.2 stable**。项目已带好 Android 与 Web 导出预设，不附带任何密钥库。渲染器为 **GL Compatibility**，以便同一工程同时导出手机与网页。竖屏设计分辨率为 **720×1280**，拉伸模式为 `canvas_items` + `expand`。

### 1. 安装 Godot 与导出模板

1. 从 [Godot 4.7.2 下载页](https://godotengine.org/download/archive/4.7.2-stable/) 安装与导出模板版本一致的编辑器。
2. 打开编辑器，菜单 **编辑器 → 管理导出模板**，安装 **4.7.2.stable**。
3. 也可以手动下载 `Godot_v4.7.2-stable_export_templates.tpz`，解压到：
   - Windows：`%APPDATA%\Godot\export_templates\4.7.2.stable\`
   - macOS：`~/Library/Application Support/Godot/export_templates/4.7.2.stable/`
   - Linux：`~/.local/share/godot/export_templates/4.7.2.stable/`

### 2. 安装 JDK 与 Android SDK

1. 安装 **JDK 17 或 21**（本仓库在 JDK 21 上打过调试包）。
2. 安装 Android 命令行工具，并至少装上：
   - `platform-tools`（提供 `adb`）
   - `build-tools` **36.0.0**（提供 `apksigner`；35 也可以用来签名）
3. 接受 SDK 协议后，目录里应能看到 `platform-tools/adb` 和 `build-tools/36.0.0/apksigner`。

本预设 **关闭了 Gradle 构建**，直接使用官方 `android_debug.apk` 模板注入游戏数据，因此 **不需要** 在项目里再安装 Android 构建模板，也 **不需要** 用 Android Studio 打开工程。签名仍然依赖 SDK 里的 `apksigner`。

### 3. 在编辑器里填写路径

打开 **编辑器 → 编辑器设置 → 导出 → Android**：

| 设置 | 填什么 |
| --- | --- |
| Android SDK 路径 | 你的 SDK 根目录（里面有 `platform-tools` 和 `build-tools`） |
| Java SDK 路径 | JDK 根目录（里面有 `bin/java`） |

本仓库不包含任何密钥库或私钥。调试签名请使用 Godot 自带的标准公开调试密钥库，不要把私人密钥库提交进仓库。

Godot 在第一次导出 Android 调试包时，会在编辑器配置目录生成这个标准调试密钥库（若还没有）：

| 项 | 标准调试值 |
| --- | --- |
| 别名 | `androiddebugkey` |
| 密钥库密码 / 密钥密码 | `android` |

在 **编辑器设置 → 导出 → Android** 里，调试密钥库、用户名、密码可以留空，让编辑器使用它刚生成的那一份。这只用于本机调试安装，不能用来上架。

### 4. 导出

1. 用 Godot 打开本项目，等待导入完成。
2. 菜单 **项目 → 导出**。
3. 选择预设 **Android**。
4. 确认：
   - 包名 `com.chengwan.emberwing`
   - 显示名「烬翼突击」
   - 架构勾选 **arm64-v8a** 与 **armeabi-v7a**
   - 导出格式为 APK（不是 AAB）
   - 「使用 Gradle 构建」为关闭
5. 点 **导出项目**，选一个路径，例如 `build/android/EmberwingAssault.apk`。调试包选 **导出调试包 / Export Debug**。
6. 安装到手机：

```bash
adb install -r build/android/EmberwingAssault.apk
```

手机需打开开发者选项里的 USB 调试。游戏为竖屏，沉浸模式。命中与轰炸会触发短震动（需要 `VIBRATE` 权限，预设里已打开）。

命令行（已配置好编辑器设置时）：

```bash
godot --headless --path . --export-debug "Android" build/android/EmberwingAssault.apk
```

### 5. 导出网页

导出预设名为 **Web**，关闭了线程与跨源隔离头，普通静态服务器即可运行。

```bash
godot --headless --path . --export-release "Web" build/web/index.html
python3 -m http.server 8741 --directory build/web
```

## 工程结构

```text
project.godot          主配置，F5 从标题开始
export_presets.cfg     Android / Web 预设
scenes/                标题与关卡
scripts/               玩家、敌人、Boss、弹幕、界面
shaders/               天空、护盾、激光、冲击波、暗角
assets/sprites/        程序绘制的机体与界面
assets/audio/          程序合成的音乐与音效
assets/fonts/          界面字体
tools/                 重新生成精灵与音频的脚本
```

## 署名与许可

游戏代码采用 [MIT](LICENSE)。

| 内容 | 许可 |
| --- | --- |
| 机体、弹幕贴图、图标、标题字 | 原创，由 `tools/render_sprites.py` 绘制 |
| 音乐与音效 | 原创程序合成，由 `tools/render_audio.py` 生成 |
| 着色器与玩法脚本 | 原创 |
| Noto Sans Bold / Regular | [SIL Open Font License 1.1](https://scripts.sil.org/OFL)，Copyright 2010–2020 Google Inc. / Google LLC |
| Droid Sans Fallback | Apache License 2.0，Copyright 2006–2010 Google Corp.。Droid 是 Google 的商标，此处只表示所使用的字体文件 |
| Godot Engine 4.7.2 | [MIT](https://godotengine.org/license) |

设计时只阅读了下列仓库的公开功能说明（自动射击、拖动、武器等级、炸弹、波次与 Boss 阶段），没有复制它们的代码或素材：

- [HurTeng/StormPlane](https://github.com/HurTeng/StormPlane)（Apache-2.0）
- [stphung/continuum](https://github.com/stphung/continuum)
- [1xiaohuozi/airplane_games](https://github.com/1xiaohuozi/airplane_games)
- [Fando/space-shooter](https://github.com/Fando/space-shooter)

重新生成美术或音频：

```bash
python3 tools/render_sprites.py
python3 tools/render_audio.py
```
