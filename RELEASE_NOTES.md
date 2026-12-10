## v2.1（versionCode 5）

桌面图标版：极简 App，点图标直接打开系统历史通知页，然后自动退出。

- 无后台服务、无常驻通知、无快捷磁贴、无权限
- 改用 PNG launcher icon（HyperOS 不渲染 vector 图标）
- 显式 ComponentName 跳转，兼容 HyperOS / Android 17

### 安装

```bash
adb install -r notif-history-launcher-v2.1.apk
```

### 首次使用

若打开后显示「历史通知已关闭」，先执行：

```bash
adb shell settings put secure notification_history_enabled 1
adb shell am force-stop com.android.settings
```

开启前的通知不会补录。

### 校验

SHA-256：`e931999052e2cfd6b70018a9d064382f3e98adb0cfda66258c708a05c02f00a2`
