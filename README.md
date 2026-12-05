# 闭馆前的第七封信

这是《移动应用开发基础》主题一的 HarmonyOS 悬疑互动应用。闭馆后的校史馆还有一张待复核的单据，上面已经填了你的名字。调查第七封信的展签、回执与旧录音，决定该把证据交给谁。

## 功能

- 五个关键决策与六项可登记档案。照片和回执可以按不同顺序调查，已获线索可在线索册里回看。
- 一个大圆满和三个坏结局。首次关键失误永久关闭本轮的大圆满路线，其后的证据和人物状态决定可选分支。
- 自动保存调查进度。应用终止并重启后恢复当前章节、证据、首次失误和结局，可确认后重新调查。
- 播放闭馆广播与馆员录音，或静音阅读线索记录。

## 开发环境与运行

使用 DevEco Studio 5.0.13.240、HarmonyOS SDK 5.0.5（API 17）、ArkTS 和 ArkUI。通过 ArkData Preferences 持久化进度。调试使用 HarmonyOS API 17 Phone 模拟器。

1. 将工程放在纯英文路径下，在 DevEco Studio 中打开含有 `build-profile.json5` 的工程根目录。
2. 在 SDK Manager 确认已安装 HarmonyOS SDK 5.0.5。通过 Device Manager 启动 API 17 或兼容的 Phone 模拟器。
3. 选择 `entry` 模块，点击 Run。

调查流程参见[软件需求说明书](docs/软件需求说明书.md)。

## 模块测试

`tests/story.test.cjs` 直接测试工程里的 ArkTS 剧情引擎，并为进度仓储提供 Mock Preferences。用例包括正常、边界、异常、四结局可达性、首次失误、存档校验和写入失败恢复。[本地实际运行日志](docs/verification/story-tests.tap)

在 PowerShell 中将下列安装路径替换为本机的 DevEco Studio 路径后运行。

```powershell
$devEco = 'D:\huawei DevEco Studio\DevEco Studio'
$env:DEVECO_SDK_HOME = Join-Path $devEco 'sdk'
& (Join-Path $devEco 'tools/node/node.exe') --test tests/story.test.cjs
```

## 实际运行录屏

[查看或下载模拟器操作录屏（MP4，30 fps，约 1 分 17 秒）](docs/demo.mp4)。录屏展示取证、重启续玩、大圆满解锁，以及「唯一责任人」「第八封信」两条坏结局路线。

## 模拟器截图

| 开场 | 调查档案 | 大圆满结局 |
| --- | --- | --- |
| <img alt="开场页面" src="docs/screenshots/home.jpeg" width="225"> | <img alt="第一幕调查档案和选项" src="docs/screenshots/investigation.jpeg" width="225"> | <img alt="全名落款结局和调查路径" src="docs/screenshots/good_ending.jpeg" width="225"> |

应用进程终止并恢复后，可以核对[完整取证后的复核选项](docs/screenshots/restored.jpeg)和[首次失误后的锁定提示](docs/screenshots/restored_locked.jpeg)。坏结局示例见[唯一责任人](docs/screenshots/bad_ending.jpeg)与[第八封信](docs/screenshots/eighth_letter.jpeg)。

<details>
<summary>封面图与录音</summary>

开场使用内置 ImageGen 按以下提示制作的原创插图，工程资产为 `entry/src/main/resources/base/media/night_gallery.jpg`。录音使用本机合成语音和自制敲击声，资源随应用发布。

> Original mobile interactive mystery game cover illustration. Wide landscape 3:2 frame of a modest Chinese university history museum gallery just after closing, seen from a low centered doorway, long rows of aged dark-wood and glass exhibition cases, nearest empty case catching an amber reflection from a small desk lamp, teal moonlight filtering through a far rectangular window, dust and faint analog film grain. Quiet psychological suspense, believable architectural photography with a subtly cinematic composition, restrained charcoal teal and warm worn brass palette, visible shadow detail. No people, creatures, logos, text, lettering, numbers, watermarks or graphic overlays. Center composition should survive vertical crop, dark near edges for an app background.

</details>
