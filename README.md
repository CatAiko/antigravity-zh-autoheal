<div align="center">

<img src="./assets/hero-banner.svg" alt="Antigravity 简体中文自愈套件" width="100%" />

<br />

[![License: MIT](https://img.shields.io/badge/License-MIT-0EA5E9.svg?style=flat-square)](./LICENSE)
[![Platform: Windows 10/11](https://img.shields.io/badge/Platform-Windows%2010%2F11-38BDF8.svg?style=flat-square)](#)
[![Zero Patch: 不改官方文件](https://img.shields.io/badge/Zero%20Patch-不改%20app.asar-10B981.svg?style=flat-square)](#)
[![Dictionary: 3,334+ 词条](https://img.shields.io/badge/简体中文词库-3%2C334%2B%20词条-818CF8.svg?style=flat-square)](#)
[![Author: Aiko](https://img.shields.io/badge/Crafted%20by-Aiko-F472B6.svg?style=flat-square)](https://github.com/CatAiko)

**给 Google Antigravity 桌面版配一个「装完就不用再管」的简体中文守护套件。**  
不改官方 `app.asar` · 不破坏数字签名 · 软件升级后自动追更词库 · 内置 4 道安全体检门禁

[🚀 30 秒快速上手](#-两种装法挑你顺手的) · [👀 界面效果对比](#-装好之后长什么样) · [🧠 为什么更新不会掉](#-为什么以前更新就掉现在不会了) · [🧹 随时恢复英文原版](#-不想用了怎么卸载)

</div>

---

## 💬 为什么要做这个小工具？

用 Google Antigravity 桌面版的时候，最让人头疼的不是它没有官方中文，而是**「每次软件一自动更新，好不容易弄好的中文就全没了」**。

去网上找一圈现有的汉化方案，基本都会踩这两个坑：
1. **暴力改包派**：直接解包替换官方的 `app.asar`。刚装上能看，但数字签名被破坏了，下次软件自动更新要么报错打不开，要么直接被还原。
2. **手动命令派**：虽然用了更安全的本地 CDP 调试协议挂载（比如优秀的开源项目 [`CHANPAJN/antigravity-langpack`](https://github.com/CHANPAJN/antigravity-langpack)），但遇到 **Antigravity 版本升级洗掉快捷方式参数**、**新版本加了新按钮词库没跟上**、或者**守护进程绑在了某个临时 Node 路径下重启后失联**，界面还是会突然变回英文，又得重新打开终端折腾一回。

我实在不想每次更新完都手动修一次，也不想换台电脑又要从头配环境，干脆把整套流程写成了一个**全自动随更自愈包（`antigravity-zh-autoheal`）**——你只需要双击一次，后面的事它自己全包了。

---

## 👀 装好之后长什么样？

<div align="center">
  <img src="./assets/before-after-ui.svg" alt="Antigravity 汉化前后对比" width="100%" />
</div>

- **全界面覆盖（3,334+ 词条）**：从侧边栏、设置项、权限弹窗，到首页的示例提示卡片，全部自然汉化。
- **代码与工程名绝不乱翻**：你的项目文件夹名、代码变量、终端报错、模型名称（如 `Gemini` / `Claude`）严格保持原样。
- **软件内直接切语言**：装好后，在 Antigravity 的 **设置 (Settings) → 外观 (Appearance) → 显示语言 (Display Language)** 里会多出一个下拉框，不用重启就能在 `简体中文`、`简体中文 (保留英文技术术语)` 和 `English (Default)` 之间秒切。

---

## 🚀 两种装法，挑你顺手的

无论你电脑上有没有装过 Node.js 或 Git，都可以直接用，**全程不需要管理员权限**。

### 方式一：下载便携包，双击搞定（最推荐，适合发给朋友或装多台电脑）

1. 在本仓库的 [Releases 页面](../../releases)（或直接点击仓库里的 [`Antigravity-ZhCN-AutoPack.zip`](./Antigravity-ZhCN-AutoPack.zip)）下载压缩包并解压。
2. 双击里面的 **`一键安装与自愈配置.cmd`**。
3. 等终端提示 `[完成]`，切回 Antigravity 窗口，中文就已经挂好了。

> 💡 **家里或公司有好几台电脑？** 把这个仅 8 KB 的 `.zip` 丢进微信或 U 盘，到另一台电脑上解压双击就能复刻一模一样的效果。

### 方式二：PowerShell 一行命令安装（适合习惯用终端的朋友）

按 `Win + X` 打开 PowerShell（普通权限即可），粘贴下面这一行命令回车：

```powershell
irm https://raw.githubusercontent.com/CatAiko/antigravity-zh-autoheal/main/antigravity-autoheal.ps1 | iex
```

---

## 🧠 为什么以前更新就掉，现在不会了？

<div align="center">
  <img src="./assets/how-it-works.svg" alt="四步全自动随更自愈原理" width="100%" />
</div>

这套脚本在原版语言包的基础上，补齐了最关键的 **4 块拼图**：

| 以前容易掉链子的地方 | 现在是怎么自动解决的 |
| :--- | :--- |
| **1. 守护进程挂在临时环境，重启就死** | 自动寻找并绑定系统独立的 `C:\Program Files\nodejs\node.exe`（如果你电脑没装 Node，会自动从 `nodejs.org` 下载官方免安装便携版并核对 SHA-256 签名），外加轻量看门狗 `aiko-watchdog.mjs`，掉线 15 秒内自动拉起。 |
| **2. Antigravity 更新后洗掉快捷方式** | 看门狗实时盯住 `Antigravity.exe` 的版本与文件变化。一旦发现软件刚刚更新，立即自动补回快捷方式的 `--remote-debugging-port=0` 参数，并在窗口首帧绘制前（约 120ms）无感接管。 |
| **3. 软件出了新版本，本地词库还是旧的** | 检测到 Antigravity 版本号升级（或每隔 12 小时），自动去上游拉取最新词库，并把你自己补充的个人词条（`dict/user-patches.zh-CN.json`）重新合入，永远不会因为更新丢词。 |
| **4. 担心自动拉取开源代码有安全风险** | **内置 4 道静态安全体检门禁**：每次拉取新词库都先放进临时隔离区，自动检查：① `0` 二进制文件（禁 `.exe/.dll/.node/.asar`）；② `package.json` `0` 外部依赖；③ `injector.js` `0` 外发网络请求、禁用 `eval`；④ 语法与 JSON 完整性自检。**4 关全过才允许更新**，任何异常自动拦截并保留当前安全版本。 |

> 🛡️ **防打断保护**：如果你正在 Antigravity 里让 AI 跑任务（`.gemini\antigravity\conversations\*.db-wal` 有近期写入），脚本会严格保持静默，**绝不会强制重启窗口打断你的工作**。

---

## 🛠️ 常用小开关与自定义

平时你完全不用管它。如果你想手动查看状态或切换语言偏好，可以随时运行：

```powershell
# 查看当前守护进程、看门狗 PID 与挂载端口状态
powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action status

# 立即强制检查并同步一次上游最新词库
powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action force-update

# 切换为「保留 Agent / Workspace / MCP 等英文术语」的程序员简中模式
node "$HOME\.antigravity-langpack\cli.mjs" lang zh-SG

# 切换回全中文模式
node "$HOME\.antigravity-langpack\cli.mjs" lang zh-CN
```

想自己改某个词的翻译？直接编辑 `C:\Users\<你的用户名>\.antigravity-langpack\dict\user-patches.zh-CN.json`，保存后每次自愈更新都会自动保留你的专属词条。

---

## 🧹 不想用了怎么卸载？

随时可以干干净净退回原版，不留任何后台进程：

- **双击卸载**：直接双击便携包里的 **`一键卸载恢复原版.cmd`**。
- **或者命令行卸载**：
  ```powershell
  powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action uninstall
  ```
执行后会自动停止看门狗与守护进程、清理开机启动项、移除快捷方式调试参数，你的 Antigravity 立即恢复为 100% 原始英文状态。

---

## 📦 仓库里都有什么？

```text
antigravity-zh-autoheal/
├── antigravity-autoheal.ps1      # 核心自愈引擎（含独立 Node 发现、4 道安全审计门禁、看门狗生成）
├── 一键安装与自愈配置.cmd         # Windows 双击即用安装入口（零门槛）
├── 一键卸载恢复原版.cmd           # Windows 双击即用卸载恢复入口
├── Antigravity-ZhCN-AutoPack.zip # 打包好的 8KB 便携压缩包，方便直接下载或发给朋友
├── assets/                       # README 配套矢量图解
└── LICENSE                       # MIT 开源协议
```

## 🙏 致谢与开源协议

- 底层多语言词典与 CDP 注入运行时基于 [CHANPAJN/antigravity-langpack](https://github.com/CHANPAJN/antigravity-langpack)（MIT License），感谢原作者的纯脚本零侵入设计。
- 全自动随更自愈看门狗、隔离区 4 道静态安全审计门禁与 Windows 便携化封装由 **Aiko** 编写维护，同样采用 [MIT License](./LICENSE) 开源，欢迎自由使用与分享。
