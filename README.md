# 通知历史入口（notif-history-launcher）

一个极简 Android 桌面 App：点图标直接打开系统「历史通知」页面，然后自己退出。

**不常驻、不后台、不占通知栏、不占快捷磁贴。** 整个 App 只有一个 Activity，零权限，零依赖。

## 它能做什么

MIUI / HyperOS（以及部分国产 ROM）把 Android 原生的「通知历史」功能藏起来了——功能还在，但设置里找不到入口。本 App 就是把这个入口做成桌面图标，一键直达。

打开历史通知后，你可以回看近期推送过的通知。典型用途：

- **微信 / QQ 消息**：对方撤回前如果已经产生通知，原始内容可能仍留在历史通知里
- **误删 / 错过的消息**：没来得及点开就被清掉的通知，可在历史里找回
- **各种推送**：快递、闹钟、验证码、日程等通知的回看

> 说明：能否看到取决于系统是否在当时记录了该条通知。历史通知只在开关开启后开始记录，开启之前的通知不会补录；通知若从未弹出过（如对方在你看手机前就撤回且未产生通知），历史里也不会有。本 App 只负责打开系统页面，不读取、不存储任何通知内容。

## 关键词

`MIUI` `HyperOS` `小米` `Xiaomi` `Redmi` `红米` `Android` `通知历史` `历史通知` `Notification History` `撤回消息` `微信撤回` `误删消息` `找回通知` `通知记录` `桌面入口`

## 背景

部分国产 ROM（实测小米 HyperOS / Android 17）在系统设置里隐藏了「通知历史」入口：

- Activity `com.android.settings/.notification.history.NotificationHistoryActivity` 存在且 `exported=true`
- 但设置 UI 里没有任何菜单能点进去（设置 → 通知与控制中心 → 通知管理里没有）
- 只能通过隐式 Intent `android.settings.NOTIFICATION_HISTORY` 直达

本 App 把这个 Intent 封装成一个桌面图标，解决「知道有这功能但找不到入口」的问题。

## 技术栈

| 项 | 值 |
| --- | --- |
| 语言 | Java 17 |
| 编译 SDK | Android 37（Android 17） |
| minSdk / targetSdk | 31 / 37 |
| 构建工具 | aapt2 37.0.0 + javac 17 + D8 + zipalign + apksigner |
| 构建方式 | 纯命令行，无 Gradle，无第三方库 |
| 依赖 | 仅 `android.jar` |
| 权限 | 无 |
| 组件 | 1 个 Activity（`MainActivity`） |

## 技术路线方案

做过三轮尝试，最终采用第三种。这里记录取舍，供类似需求参考。

### 方案一：Quick Settings 自定义磁贴（失败）

写一个 `TileService`，声明 `android.permission.BIND_QUICK_SETTINGS_TILE`，在 `onClick()` 里启动历史通知页，并把
`custom(com.package/.TileService)` 写进 `Settings.Secure.sysui_qs_tiles`。

**结果**：磁贴配置写进去了，SystemUI 也重启了，但 HyperOS 的控制中心直接过滤第三方 `custom(...)` 磁贴——面板里根本不生成图标，点击无从谈起。

**结论**：依赖 ROM 对第三方 QS tile 的支持，不可靠。

### 方案二：常驻通知入口（弃用）

用 `BootReceiver` 发一条 `ongoing` 通知，PendingIntent 指向历史通知页，状态栏常驻一个图标。

**结果**：功能可用，但违反「不占通知栏」的要求——用户明确不希望通知栏多一条常驻项，且开机自启在 HyperOS 上可能被冻结策略拦截，需要手动补发广播。

**结论**：能用但侵入性太强，弃用。

### 方案三：纯 Activity 跳转（最终方案）

桌面放一个 LAUNCHER Activity，主题用 `Theme.Translucent.NoTitleBar`（不闪白屏），`onCreate()` 里显式启动
`com.android.settings/.notification.history.NotificationHistoryActivity`，然后立刻 `finish()` 自退。

**优点**：
- 无 Service、无 Receiver、无通知、无磁贴、无权限
- 进程在跳转完成后即可被回收，几乎零后台占用
- 完全不依赖 ROM 的 QS 定制或通知权限

**关键实现点**：
1. 用**显式 ComponentName**，比隐式 action 更稳，避免被其他 App 的 intent-filter 拦截。
2. 加 `FLAG_ACTIVITY_NEW_TASK`（从 Activity 启动也带上，兼容不同启动来源）。
3. 主题用 Translucent，避免短暂白屏闪烁。
4. `startActivity()` 后立刻 `finish()`，不让自己的 Activity 留在回退栈。

## 源码结构

```
.
├── AndroidManifest.xml                       # 仅声明 MainActivity（LAUNCHER）
├── app/src/main/java/.../MainActivity.java   # 全部逻辑，约 15 行
├── tools/GenIcon.java                        # 生成 PNG 桌面图标（见下方为什么）
├── res/drawable/ic_history.xml               # 早期矢量图标，保留作记录
├── app/release/apk.base64.txt                # 预编译 APK 的 base64（文本入库）
├── build.sh                                  # 纯命令行一键构建
└── .github/workflows/release.yml             # 推 main 自动发 Release
```

**为什么图标用 Java 生成而不是提交 PNG**：HyperOS 桌面不渲染 vector XML 格式的 launcher icon（显示空白），必须用 PNG。把 PNG 生成逻辑写成 `GenIcon.java`，构建时生成，源码树里不放中间二进制；预编译包以 base64 文本存在 `app/release/apk.base64.txt`，Release 里可下载 APK。

## 构建

需要 Android SDK（build-tools 37.0.0 + platform android-37.0）和 JDK 17：

```bash
export ANDROID_SDK_ROOT=/path/to/android/sdk
bash build.sh
```

产物：`app/release/notif-history-launcher-v2.1.apk`，签名使用构建脚本自动生成的 debug keystore（仅用于本地安装，不要用于正式分发）。

## 安装与使用

```bash
adb install -r app/release/notif-history-launcher-v2.1.apk
```

桌面上出现「通知历史」图标，点击即进入系统历史通知页。

> 注意：历史通知功能本身需要在系统设置里处于开启状态。第一次打开若显示「历史通知已关闭」，先用下面的 adb 命令开启：
> ```bash
> adb shell settings put secure notification_history_enabled 1
> adb shell am force-stop com.android.settings
> ```
> 开启前的通知不会补录，只能记录开启之后产生的通知。

## Release

预编译 APK 以 base64 文本形式存在 `app/release/apk.base64.txt`（GitHub API 传不了二进制）。

推送到 `main` 时，`.github/workflows/release.yml` 自动把 base64 还原成 APK，创建 `v2.1` Release 并上传安装包。重复推送会更新同一个 Release。

本地若要还原：

```bash
base64 -d app/release/apk.base64.txt > notif-history-launcher-v2.1.apk
```

## License

MIT
