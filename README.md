<div align="center">

<img src="./assets/hero-showcase.png" alt="Antigravity 简体中文随更自愈套件" width="100%" />

<br />

[![License: MIT](https://img.shields.io/badge/License-MIT-0F172A.svg?style=flat-square)](./LICENSE)
[![Platform: Windows 10/11](https://img.shields.io/badge/Windows-10%20%2F%2011%20(x64)-1D4ED8.svg?style=flat-square)](#)
[![Zero Patch: 不改 app.asar](https://img.shields.io/badge/Zero%20Patch-不改%20app.asar-059669.svg?style=flat-square)](#)
[![Dict: 3,334+ 词条](https://img.shields.io/badge/简体中文词库-3%2C334%2B%20词条-334155.svg?style=flat-square)](#)
[![Crafted by Aiko](https://img.shields.io/badge/Crafted%20by-Aiko-475569.svg?style=flat-square)](https://github.com/CatAiko)

<br />

[怎么安装](#怎么装挑你顺手的) · [实机效果](#装好之后的效果) · [为什么更新不掉中文](#它是怎么做到更新不掉中文的) · [常用命令与自定义](#平时怎么查状态或切语言) · [卸载还原](#卸载与恢复原版)

</div>

---

## 这个东西解决什么问题

如果你在 Windows 上日常用 Google Antigravity 桌面版，大概率经历过这件事：前一天刚把界面调成中文，第二天软件自动升了个小版本（比如从 `2.35.1` 升到 `2.41.1`），一打开窗口，满屏又变回英文了。

去翻一圈市面上的汉化路子，基本逃不开这几个麻烦：

1. 直接解包改官方安装目录里的 `app.asar`。装完当天能看，但破坏了客户端签名，下次自动更新要么直接报错打不开，要么被安装程序全盘覆盖。
2. 用本地 CDP 调试协议挂载（比如底子很好的开源项目 [`CHANPAJN/antigravity-langpack`](https://github.com/CHANPAJN/antigravity-langpack)）。它不改官方文件，安全很多，但实际用下来还是会在三个地方掉链子：
   - Antigravity 每次升级都会重写桌面和开始菜单的快捷方式，把 `--remote-debugging-port=0` 调试参数洗掉；
   - 新版本加了一堆新菜单和按钮，本地旧词库没同步，界面变成半中半英；
   - 很多人第一次安装时是在某个工具自带的临时终端里跑的，一旦那个工具关掉或者电脑重启，开机启动项里绑定的临时 `node.exe` 路径直接失效（`daemonPid: 0`），后台守护进程就彻底歇菜了。

我不想每次软件一更新就重新打开终端修一遍，也不想换台电脑又要从头配环境，所以把整套「环境锁定 + 版本监控 + 安全体检 + 自动重挂」封装成了这个 **`antigravity-zh-autoheal`**。装一次之后，它就在后台自己跑完所有闭环，你只管正常用软件就行。

---

## 怎么装（挑你顺手的）

不管你的电脑上有没有装过 Node.js 或 Git，都可以直接用，**全程不需要管理员权限**。

### 方法一：下载 8 KB 便携包，双击搞定（推荐，适合发给朋友或装多台电脑）

1. 到右侧 [Releases 页面](../../releases)（或者直接点仓库里的 [`Antigravity-ZhCN-AutoPack.zip`](./Antigravity-ZhCN-AutoPack.zip)）下载压缩包并解压。
2. 双击运行里面的 **`一键安装与自愈配置.cmd`**。
3. 等黑框提示完成，切回 Antigravity 窗口，界面就已经切好简体中文了。

> 如果你手头有台式机和笔记本多台设备，把这个 8 KB 的 `.zip` 丢进微信或 U 盘，到另一台电脑解压双击就能配好一模一样的自愈环境。

### 方法二：PowerShell 一行命令安装

按 `Win + X` 打开 PowerShell（普通用户权限即可），粘贴下面这行命令回车：

```powershell
irm https://raw.githubusercontent.com/CatAiko/antigravity-zh-autoheal/main/antigravity-autoheal.ps1 | iex
```

---

## 装好之后的效果

<div align="center">
  <img src="./assets/ui-comparison.png" alt="Antigravity 界面汉化前后对比" width="100%" />
</div>

实际用起来有三个细节是我自己很看重的：

- **不会乱翻你的项目名和代码**：汉化只作用于 Antigravity 的系统界面（侧边栏、设置页、权限确认框、状态栏以及首页的 3 张示例提示卡片，共 3,334+ 词条）。你自己的工程文件夹名（例如图里的 `02_Data Collection`）、代码里的变量符号、终端输出、以及模型名字（`Gemini 2.5 Pro` / `Claude`）一律原样保留。
- **软件里直接切语言，不用重启**：装好之后，打开 Antigravity 的 **设置 (Settings) → 外观 (Appearance) → 显示语言 (Display Language)**，会直接多出一个语言下拉框。你可以在下面三种模式之间随时秒切：
  - `简体中文 (zh-CN)`：全界面中文；
  - `简体中文 · 英文术语保留 (zh-SG)`：界面中文，但把 `Agent`、`Workspace`、`MCP` 等高频开发词汇留作英文；
  - `English (Default)`：立刻退回原版英文。
- **干活时绝不弹窗或强行重启**：如果脚本检测到你正在 Antigravity 里跟 AI 对话（即 `.gemini\antigravity\conversations\*.db-wal` 近期有写入），它会保持静默，绝不会为了挂载参数强行重启窗口打断你的思路。

---

## 它是怎么做到「更新不掉中文」的

<div align="center">
  <img src="./assets/autoheal-architecture.png" alt="Aiko AutoHeal 四步随更自愈流水线与四道安全门禁" width="100%" />
</div>

整个自愈逻辑拆开看其实很直接，一共四步：

### 1. 脱离临时环境，绑定独立 Node 运行时与看门狗
安装时脚本会优先找你系统里的独立 `C:\Program Files\nodejs\node.exe`（要求 `>= 22.13`）。如果你电脑没装 Node，它会自动从 `nodejs.org` 下载官方免安装便携版到 `~/.antigravity-langpack/.runtime/node`，并强制核对官方 `SHASUMS256.txt` 的 SHA-256 签名。随后在当前用户的开机启动目录注册轻量看门狗 `src/aiko-watchdog.mjs`，每 15 秒检查一次守护进程，掉线自动拉起。

### 2. 盯住主程序版本变化，120ms 无感接管
看门狗会记录 `Antigravity.exe` 的文件时间戳、体积与版本号。一旦发现客户端刚刚自动更新完，立刻把桌面与开始菜单快捷方式里被洗掉的 `--remote-debugging-port=0` 参数补回去；即使你是从更新器直接拉起的新窗口，守护进程也会在窗口首帧渲染前（约 120ms）完成接管。

### 3. 临时隔离区拉新词库，先过 4 道静态安全体检
每次检测到 Antigravity 版本号升级（或者每隔 12 小时），脚本会自动去上游检查有没有补充新版本的中文词条。为了防止开源仓库上游万一出现供应链投毒，拉下来的代码**不会直接覆盖本地目录**，而是先放进 `%TEMP%\agy-audit-*` 隔离目录连过 4 道安检：
- **Gate 1（禁二进制）**：全仓扫描，禁止出现任何 `.exe`、`.dll`、`.node`、`.so`、`.dylib`、`.bin`、`.asar` 文件；
- **Gate 2（零外部依赖）**：检查 `package.json`，禁止存在任何 `dependencies` 或 `optionalDependencies`；
- **Gate 3（禁外发请求与动态执行）**：扫描注入脚本 `src/injector.js`，禁止出现任何 `fetch(`、`XMLHttpRequest`、`WebSocket(`、`sendBeacon`、`eval(`、`new Function(` 或外部 `http(s)://` 链接；
- **Gate 4（词典与语法自检）**：调用 `node cli.mjs check` 校验所有脚本语法与 JSON 词典结构完整性。

只有这 4 关全部通过，新词库才会被合并到本地；但凡有一项异常，立刻熔断拦截并继续使用你本机已有的安全版本。

### 4. 自动重刷个人专属词条
上游词库同步完之后，脚本会自动把你在 `dict/user-patches.zh-CN.json` 里自定义的词条（默认内置了首页三张示例卡片的自然中文翻译）重新刷入，不会因为升级把你自己的词条冲掉。

---

## 平时怎么查状态或切语言

装好之后平时完全不用管它。如果你偶尔想看一眼后台跑得正不正常，或者想自己改几个词的翻译，可以用下面这几条命令：

```powershell
# 查看当前看门狗 PID、守护进程 PID、绑定的独立 Node 路径与本地挂载端口
powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action status

# 不等自动巡检，立刻手动拉取并体检一次上游最新词库
powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action force-update

# 切换为「保留 Agent / Workspace / MCP 等英文术语」的简中模式
node "$HOME\.antigravity-langpack\cli.mjs" lang zh-SG

# 切换回全中文模式
node "$HOME\.antigravity-langpack\cli.mjs" lang zh-CN
```

想自己调整某个词的译法？直接用记事本或编辑器打开 `C:\Users\<你的用户名>\.antigravity-langpack\dict\user-patches.zh-CN.json`，按里面的 JSON 键值对格式加一行就行，以后每次更新都会自动保留。

---

## 卸载与恢复原版

什么时候不想用了，可以干干净净退回英文原版，不留任何后台进程或开机启动项：

- **双击卸载**：直接双击便携包里的 **`一键卸载恢复原版.cmd`**。
- **命令行卸载**：
  ```powershell
  powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action uninstall
  ```

执行后会自动停掉看门狗与守护进程、清理开机启动目录里的快捷方式、移除 Antigravity 快捷方式上的调试参数，软件即刻恢复 100% 原始英文状态。

---

## 仓库文件一览

```text
antigravity-zh-autoheal/
├── antigravity-autoheal.ps1      # 核心自愈脚本（独立 Node 发现、隔离区 4 道安检门禁、看门狗生成）
├── 一键安装与自愈配置.cmd         # Windows 双击安装入口
├── 一键卸载恢复原版.cmd           # Windows 双击卸载还原入口
├── Antigravity-ZhCN-AutoPack.zip # 打包好的 8 KB 便携包，方便直接下载或发给朋友
├── assets/                       # README 配套 2x Retina 实机对比与架构图解
└── LICENSE                       # MIT 开源协议
```

## 致谢与协议

- 底层多语言词典与本地 CDP 注入机制来自 [CHANPAJN/antigravity-langpack](https://github.com/CHANPAJN/antigravity-langpack)（MIT License），感谢原作者干净的零侵入设计。
- 全自动随更自愈看门狗、隔离区 4 道静态安全体检门禁与 Windows 便携化封装由 **Aiko** 编写维护，同样以 [MIT License](./LICENSE) 开源。
