# 把 Sylvain Life 装到 iPhone（免费）

整个过程只在第一次需要电脑和数据线，大约 20 到 30 分钟。之后更新 App、续签都在手机上完成。

用到两个免费工具，都是开源的：
- **SideStore**：手机上的安装器。它用你的 Apple ID 给 App 签名，签名到期前会自动续签。
- **iloader**：电脑上的小工具，只用一次，作用是把 SideStore 装进手机。

> 涉及 Apple ID 的地方都要你自己输入。建议专门注册一个 Apple ID 小号来用，你的主账号就不会出现在第三方工具里。

## 一、准备（在 iPhone 上）

1. 打开 App Store，搜索并安装 **LocalDevVPN**。它是免费的，SideStore 安装和续签 App 时要用到它。
2. 打开"设置 → 隐私与安全性"，拉到最下面找"开发者模式"，把它打开，手机会重启。如果现在找不到这一项，可以先跳过，等第二步装完 SideStore 后再回来打开。

## 二、用 Mac 把 SideStore 装进手机（只做一次）

1. 在 Mac 上下载 iloader。只从官方渠道下载：https://iloader.app 或 https://github.com/nab138/iloader/releases
2. 用数据线把 iPhone 连到 Mac。手机上弹出"要信任此电脑吗"时，点"信任"。
3. 打开 iloader，登录 Apple ID，点 **Install SideStore**。iloader 会顺便把一个"配对文件"放进手机，SideStore 以后能在手机上自己续签，靠的就是这个文件。
4. 在 iPhone 上打开"设置 → 通用 → VPN 与设备管理"，点你的 Apple ID，选"信任"。

## 三、安装 Sylvain Life

1. 打开 LocalDevVPN，点连接。
2. 打开 SideStore，第一次使用时登录同一个 Apple ID。
3. 用 Safari 打开 https://github.com/siyangqu2024-afk/sylvain-life/releases/latest ，点 **SylvainLife.ipa** 下载。
4. 下载完成后，点 Safari 的下载列表，找到这个文件，点分享，选 **SideStore**。也可以在 SideStore 的"My Apps"里点左上角的 **+**，从"文件"中选这个 ipa。
5. 等安装完成，主屏幕上会出现绿色日出图标的 **Sylvain**。

## 四、第一次打开 App

1. 点"选择文件夹"，选 iCloud Drive 里的 `Sylvain Life` 文件夹，要和 Mac 上选的是同一个。
2. 如果 Mac 那边已经建好了文件，就点"重新读取"。

## 五、平时要注意的

- **续签**：免费 Apple ID 的签名有效期是 7 天，SideStore 会在后台自动续签。如果某天 App 打不开了，打开 LocalDevVPN 连接，再打开 SideStore，点 **Refresh All** 就好。数据都在 iCloud 的文本里，不会丢。
- **更新**：以后代码有改动，GitHub 会自动编译新版本。在 Releases 页面下载新的 ipa，用 SideStore 再装一次就行。
- **App 数量**：免费账号同时只能装 3 个侧载 App，SideStore 自己也算一个。
- **iOS 升级后打不开**：先去 SideStore 官网 https://docs.sidestore.io 看有没有新版本。
