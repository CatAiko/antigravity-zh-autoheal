<p align="center">
  <img src="./assets/readme/hero.svg" width="100%" alt="Antigravity 简体中文随更自愈套件：装一次就不用再管，客户端每次自动升级，后台在窗口首帧前把简体中文无感挂回去" />
</p>

<p align="center">
  <a href="https://github.com/CatAiko/antigravity-zh-autoheal/releases/download/v1.1.0/Antigravity-ZhCN-AutoPack.zip"><strong>下载 8 KB 便携包（v1.1.0）</strong></a> ·
  <a href="#30-秒快速安装">快速安装</a> ·
  <a href="#界面汉化与三档语言模式">三档语言模式</a> ·
  <a href="#随更自愈机制与方案对比">随更自愈原理</a> ·
  <a href="#常用命令与卸载还原">命令与卸载</a> ·
  <a href="./LICENSE">MIT 协议</a>
</p>

为 Windows 版 **Google Antigravity** 打造的零改包简体中文随更自愈套件。全程不修改官方安装目录里的 `app.asar`、不破坏客户端数字签名，通过本地 `127.0.0.1` 调试接口在窗口渲染首帧动态挂载 **3,334+ 条**简体中文词条。

本仓库（`CatAiko/antigravity-zh-autoheal`）基于开源语言包 [`CHANPAJN/antigravity-langpack`](https://github.com/CHANPAJN/antigravity-langpack) 构建，专门解决日常高频使用的三处痛点：**客户端自动升级洗掉快捷方式参数**、**新版菜单词条未同步导致半中半英**，以及**守护进程挂在临时终端导致电脑重启后失联**。

---

## 30 秒快速安装

全程只需普通用户权限，电脑未安装 Node.js 或 Git 也可直接运行。

### 方式一：下载 8 KB 便携包双击运行（推荐，适合多台电脑或分享）

1. 下载 **[Antigravity-ZhCN-AutoPack.zip](https://github.com/CatAiko/antigravity-zh-autoheal/releases/download/v1.1.0/Antigravity-ZhCN-AutoPack.zip)** 并解压到任意文件夹。
2. 双击运行 **`一键安装与自愈配置.cmd`**。
3. 等待窗口提示完成，切回 Antigravity 即可看到简体中文界面。

### 方式二：PowerShell 一行命令安装

按 `Win + X` 打开 PowerShell，粘贴以下命令回车：

```powershell
irm https://raw.githubusercontent.com/CatAiko/antigravity-zh-autoheal/main/antigravity-autoheal.ps1 | iex
```

---

## 界面汉化与三档语言模式

<p align="center">
  <img src="./assets/readme/modes-comparison.svg" width="100%" alt="界面汉化与三档语言模式对照：支持全中文模式 zh-CN、英文术语保留模式 zh-SG 与原版英文窗口内秒切" />
</p>

安装后，可在 Antigravity 窗口内按 **`Ctrl + Alt + L`**，或打开 **设置（Settings）→ 外观（Appearance）→ 显示语言** 实时切换，无需重启软件：

| 语言模式 | 适用场景 | 界面表现 |
| :--- | :--- | :--- |
| **`简体中文 (zh-CN)`** | 默认推荐，日常全中文顺畅阅读 | 侧边栏、设置页、权限弹窗、状态栏及首页示例卡片全部汉化 |
| **`术语保留 (zh-SG)`** | 习惯英文工程术语的开发者 | 界面主体为中文，保留 `Agent`、`Workspace`、`Rules`、`MCP`、`Terminal` 等术语原词 |
| **`English (Default)`** | 需要核对英文原版菜单或截图 | 即刻还原 100% 官方英文界面 |

- **严守翻译边界**：仅替换客户端固定 UI 标签。你的项目文件夹名、代码符号、终端输出日志以及模型名称（如 `Gemini 2.5 Pro`、`Claude`）一律原样保留。
- **自定义词条持久保留**：个人微调词条存放在 `~/.antigravity-langpack/dict/user-patches.zh-CN.json`，每次上游词库更新后会自动重新合入。

---

## 随更自愈机制与方案对比

<p align="center">
  <img src="./assets/readme/autoheal-pipeline.svg" width="100%" alt="三项随更自愈机制：锁定独立 Node 运行时、升级后 120ms 首帧接管、隔离区 4 道静态安检" />
</p>

| 对比维度 | 传统解包改 `app.asar` | 常规 CDP 汉化脚本 | 本套件（Aiko AutoHeal） |
| :--- | :--- | :--- | :--- |
| **官方文件与签名** | 破坏数字签名，易报错无法启动 | 0 修改官方文件 | **0 修改官方文件，保留完整签名** |
| **客户端自动升级后** | 被安装程序全量覆盖，汉化失效 | 快捷方式参数被洗掉，退回英文 | **看门狗秒级补回参数，120ms 首帧重挂** |
| **电脑重启后自启** | 无需后台，但每次升级需重打补丁 | 若首次在临时终端安装，重启即失联 | **自动绑定独立或官方免安装 Node，长久在线** |
| **新版新增菜单词条** | 需手动找新版补丁包重装 | 需手动执行 `git pull` 更新 | **检测到版本升级自动拉取新词库并合入** |
| **上游代码安全性** | 不透明二进制或整包替换 | 直接拉取覆盖本地目录 | **先入 `%TEMP%` 隔离区通过 4 道静态安检再放行** |

<details>
<summary><strong>查看隔离区 4 道静态安全体检规则（防上游供应链异常）</strong></summary>

每次看门狗检测到客户端版本升级（或每隔 12 小时巡检）拉取上游词库时，代码不会直接写入工作目录，而是先在 `%TEMP%\agy-audit-*` 隔离区依次执行 4 道静态检查：

1. **Gate 1 · 禁二进制文件**：全仓扫描，禁止包含 `.exe`、`.dll`、`.node`、`.so`、`.dylib`、`.bin`、`.asar` 等可执行或归档文件。
2. **Gate 2 · 零外部依赖**：解析 `package.json`，禁止存在任何 `dependencies` 或 `optionalDependencies`。
3. **Gate 3 · 禁外发请求与动态执行**：扫描 `src/injector.js`，禁止出现 `fetch(`、`XMLHttpRequest`、`WebSocket(`、`sendBeacon`、`eval(`、`new Function(` 或任何外部 `http(s)://` 链接。
4. **Gate 4 · 语法与词典完整性自检**：执行 `node cli.mjs check` 校验脚本语法与 JSON 词典结构。

任一关卡未通过即刻熔断丢弃，继续保留本机已验证的安全词库运行。

</details>

---

## 常用命令与卸载还原

平时无需人工干预。如需手动查看运行状态、切换语言或彻底卸载，可执行以下操作：

| 操作目标 | 执行方式 / 命令 |
| :--- | :--- |
| **查看自愈与挂载状态** | `powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action status` |
| **立即拉取并体检最新词库** | `powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action force-update` |
| **命令行切换语言模式** | `node "$HOME\.antigravity-langpack\cli.mjs" lang zh-CN`（或 `zh-SG` / `en`） |
| **彻底卸载并恢复英文原版** | 双击便携包内的 **`一键卸载恢复原版.cmd`**，或运行：<br>`powershell -ExecutionPolicy Bypass -File "$HOME\.antigravity-langpack\auto-heal.ps1" -Action uninstall` |

执行卸载后，脚本会停止后台看门狗与守护进程、移除开机启动项并清理快捷方式调试参数，客户端即刻恢复原始状态。

---

## 常见问题（FAQ）

<details>
<summary><strong>1. 我正在和 AI 对话时，后台自愈更新会强行重启窗口打断我吗？</strong></summary>

**不会。** 脚本会检查 `~/.gemini/antigravity/conversations/*.db-wal` 的实时写入状态。一旦检测到近期有活跃对话，任何需要重启窗口的操作都会自动推迟，仅对当前已开启端口的窗口执行无感热挂载。

</details>

<details>
<summary><strong>2. 把便携包发给没有装过 Node.js 的电脑，能直接双击用吗？</strong></summary>

**可以。** 安装脚本会先查找系统独立的 `C:\Program Files\nodejs\node.exe`（要求 `>= 22.13`）。如果目标电脑未安装 Node.js，或者当前只存在其他软件内置的临时 Node 环境，脚本会自动从 `nodejs.org` 拉取官方免安装便携版至 `~/.antigravity-langpack/.runtime/node`，并在校核官方 `SHASUMS256.txt` 签名通过后绑定使用。

</details>

---

## 致谢与协议

- **上游词库与注入引擎**：感谢 [`CHANPAJN/antigravity-langpack`](https://github.com/CHANPAJN/antigravity-langpack) 提供的开源多语言词典与本地 CDP 挂载实现。
- **随更自愈与安全门禁**：独立运行时锁定、版本升级感知、隔离区 4 道静态安检门禁及 Windows 便携包由 **Aiko** 编写维护。
- **开源协议**：[MIT License](./LICENSE)。
