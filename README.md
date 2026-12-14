# Sylvain Life

Mac 和 iPhone 共用的原生 App，用于记录生活。所有记录都保存在一份纯文本文件 `Sylvain-Life.txt` 里，文件放在 iCloud Drive，两台设备选同一个文件夹就会同步。这份文件用任何编辑器都能打开，也可以直接交给任何 AI 读。

App 里有这几项：
- **今天**：写下今天最值得照顾的一件事，再看本周健康、财富、亲情、先停这四行。
- **随手记**：分"想法"和"今天值得记住的"两种。iPhone 上可以用键盘上的麦克风语音输入。
- **周回顾**：自动列出过去 7 天的记录，写三行回顾，再改好下周的四行。
- **文本与交接**：一键复制交接内容给 AI；分享全文；导入网页版下载的 .txt。

## 第一次使用（两台设备都要做）

1. 在 iCloud Drive 里新建一个文件夹，名字叫 `Sylvain Life`。
2. 打开 App，点"选择文件夹"，选中这个文件夹。
3. 先在第一台设备上点"用第一周建议开始"，或者"导入网页版下载的 .txt"。
4. 等 iCloud 同步一会儿，在另一台设备上选同一个文件夹，点"重新读取"。

## Mac 版

本机构建只需要 Command Line Tools，不用装 Xcode：

```bash
zsh scripts/build-mac.sh
```

构建出来的是 `build/Sylvain Life.app`，把它拖进"应用程序"文件夹就能用。

## iPhone 版（免费，用 GitHub 构建 + SideStore 安装）

1. 把这个文件夹推送到你自己的 GitHub 仓库。仓库公开的话，构建基本免费。GitHub Actions 会自动构建，产出 `SylvainLife.ipa` 和 `SylvainLife-macOS.zip`，放在仓库的 **Releases** 页面。
2. 在 iPhone 上装好 SideStore，按官方指南操作：https://docs.sidestore.io 。装的时候要登录 Apple ID，建议用一个专门的小号。
3. 在 iPhone 上用 Safari 打开 Releases 页面，下载 `SylvainLife.ipa`，用 SideStore 打开并安装。
4. 用免费 Apple ID 安装的 App 每 7 天要续签一次。SideStore 可以在手机上自动续签，偶尔失败的话，在 SideStore 里点一下刷新就恢复。数据都在 iCloud 的文本里，不会丢。

## 数据格式

每一行的含义：
- `今天  ｜ …`：今天最值得照顾的一件事
- `→ 2026-12-14 09:24 …`：一条随手记，最新的在最上面。"今天值得记住的"这类记录以 `今天值得记住的是：` 开头。
- `本周  ｜ 12 月 14 日至 20 日`，下面是健康、财富、亲情、先停四行
- 从"使用方法"开始的说明部分，App 会原样保留，不做改动
- 文件末尾的 `2026-12-20　实际发生了 …　我想记住 …　下周只改 …`：每次周回顾一行

App 只读写这一个文件。
