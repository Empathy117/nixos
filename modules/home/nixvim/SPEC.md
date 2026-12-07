# Agentic Coding Nixvim Specification (`SPEC.md`)

> 参考蓝本：Takuya (Dev as Life) — *Effective Neovim setup for agentic coding towards 2027*  
> 运行基座：Neovim 0.12+ / Nixvim（纯声明式构建，零 `mason.nvim`、零运行时命令式包管理）

本文档是当前 Neovim 配置的**自然语言规范（Spec Note）**。后续新增功能、调整按键或排障时，优先修改本规范并交由 AI Agent 同步生成/更新 `config/*.nix`。

---

## 1. 设计原则与定位

1. **Code Review 优先于手写代码**：围绕快速浏览代码、对比 Diff、暂存 Hunk、追溯 Blame 与提取 AI 上下文而设计。
2. **纯声明式与可复现（Nix-native）**：
   - 插件、Treesitter 语法树、LSP 与 Formatter 二进制全部由 Nixpkgs / Nixvim 声明注入。
   - 语言服务器开启 `packageFallback = true`：开箱即用内置工具链；进入项目 `nix develop` / `direnv` 时自动优先使用项目 `devShell` 中的版本。
3. **双入口复用**：
   - `modules/home/nixvim/config/` 为纯 Nixvim 模块，既通过 `flake.nix` 暴露 `packages.<system>.nvim`（支持 `nix run .#nvim` 独立验证），也通过 `modules/home/nixvim/default.nix` 注入 macOS 与 WSL 的 Home Manager。

---

## 2. 目录结构

```text
modules/home/nixvim/
├── SPEC.md             # 自然语言需求规范（本文件）
├── default.nix         # Home Manager 桥接入口（MacBook-Pro / WSL 共用）
└── config/             # 纯 Nixvim 模块（供 nix run .#nvim 与 HM 共享）
    ├── default.nix     # 模块聚合与基础命令行工具（rg / fd / git / lazygit）
    ├── options.nix     # 编辑器行为、折叠、复制闪烁、单激活窗口 cursorline、ui2
    ├── keymaps.nix     # 分屏、窗口跳转、Tab、剪贴板保护、隐藏 Buffer 清理、mini.surround
    ├── ui.nix          # Solarized Osaka 透明主题、mini.icons、Lualine 梯形 Tabline、Incline 浮标、色彩/TODO/缩进线
    ├── navigation.nix  # Snacks Picker (;f/;r/;;/\\/;h) 与 Oil 文件管理 (sf)
    ├── lsp.nix         # Treesitter、主力语言栈 LSP、圆点诊断、Blink 补全、Conform (:ToggleFormatter)
    ├── review.nix      # mini.diff、CodeDiff (<leader>dv)、Lazygit (;g)、Git Blame
    └── ai-context.nix  # AI 上下文提取 (<leader>yf / <leader>yp / <leader>ya / <leader>j / <leader>cc / <leader>ce / <leader>cE)
```

---

## 3. 基础行为与核心按键规范

- **Leader 键**：`<Space>`
- **搜索与持久化撤销**：`ignorecase = true`、`smartcase = true`、`undofile = true`
- **分屏与导航**：
  - `ss`：水平分屏（`splitbelow`）
  - `sv`：垂直分屏（`splitright`）
  - `sh` / `sj` / `sk` / `sl`：在左/下/上/右分屏间跳转
- **成对符号编辑（`mini.surround`）**：
  - `sa` 添加，`sd` 删除，`sr` 替换。普通模式下 `saiw"` 给当前单词加双引号，可视模式下选中文字后按 `sa"`。
  - `Vj` 选中两整行后按 `sa}`，大括号各占一行，选中的内容缩进一级。
  - `s]` / `s[` 向右 / 向左查找成对符号，`sH` 高亮成对符号。
- **标签页与缓冲区**：
  - `te`：新建标签页（`:tabedit`）
  - `<Tab>` / `<S-Tab>`：循环切换下/上一标签页
  - `x`、`<leader>d`（Normal / Visual）：写入黑洞寄存器 `"_`，删除不污染系统剪贴板与 Yank 寄存器
  - `<leader>bd`：清理所有**未修改且当前未显示在任何窗口**的隐藏缓冲区（未保存缓冲区保持开启）
- **交互细节**：
  - 支持 Treesitter 代码折叠（`zc` / `zo` / `za` / `zR` / `zM`），默认全部展开（`foldlevel = 99`）
  - Yank 复制文本时短暂高亮闪烁（`vim.hl.on_yank`）
  - 仅在当前激活焦点窗口显示 `cursorline`，离开窗口自动隐藏
  - 启用 Neovim 0.12 原生 `vim._core.ui2` 消息体验

---

## 4. UI 与视觉系统规范

- **主题**：`solarized-osaka`（开启 `transparent = true`，浮动窗与侧栏透明）
- **图标**：`mini.icons`（开启 `mockDevIcons = true` 统一接管全套插件图标）
- **状态栏与梯形标签栏（`lualine`）**：
  - `globalstatus = true` 全局单状态栏
  - 顶部 Tabline 采用梯形斜切分隔符（`` / ``），当处于 `oil://` 目录视图时在标签上直观显示当前目录名
- **分屏精简路径浮标（`incline.nvim`）**：
  - 每个分屏右上角显示图标 + 压缩路径（如 `modules/…/ui.nix`），未保存附加 `[+]`
  - 光标移动到首行与浮标重合时自动隐藏（`hide.cursorline = true`）
- **视觉增强**：
  - `snacks.indent` + `snacks.statuscolumn`：作用域缩进线与整洁状态列
  - `snacks.words`：自动高亮光标所在符号词
  - `snacks.notifier`：接管 `vim.notify`
  - `nvim-highlight-colors`：Hex / RGB / HSL 颜色值直接背景着色高亮
  - `todo-comments.nvim`：高亮并检索 `TODO` / `FIXME` / `HACK` / `NOTE` / `WARN`

---

## 5. 代码浏览、LSP 与主力语言栈规范

### 5.1 查找、跳转与文件管理
| 按键 | 功能 | 实现 |
| :--- | :--- | :--- |
| `;f` | 查找文件（含隐藏文件，排除 `.git`） | `Snacks.picker.files({ hidden = true })` |
| `;r` | 全局实时文本搜索（Live Grep） | `Snacks.picker.grep({ hidden = true })` |
| `;;` | 恢复上一次 Picker 会话 | `Snacks.picker.resume()` |
| `\\` | 列出当前已打开缓冲区 | `Snacks.picker.buffers()` |
| `;h` | 浏览当前工作区 Git Hunks | `Snacks.picker.git_diff()` |
| `sf` | 打开目录编辑器并附带实时预览 | `oil.nvim`（显示图标、权限、大小、修改时间） |
| `;s` | 输入目标文字，再按标签跳转 | `flash.nvim` |
| `;S` | 按标签选择光标处的 Treesitter 节点 | `flash.nvim` |

### 5.2 主力语言栈（Nix 声明式注入 + `devShell` 优先覆盖）
| 语言栈 | Language Server (`vim.lsp`) | Formatter (`conform.nvim`) |
| :--- | :--- | :--- |
| **TypeScript / JS / JSON / YAML / MD** | `vtsls`, `jsonls`, `yamlls`, `marksman` | `prettierd`（回退 `prettier`） |
| **Rust / TOML** | `rust_analyzer`（`clippy` 检查）, `taplo` | `rustfmt`, `taplo` |
| **Python** | `pyright` + `ruff` | `ruff_organize_imports` + `ruff_format` |
| **Shell (`sh`/`bash`/`zsh`)** | `bashls`（含 `shellcheck`） | `shfmt` |
| **C / C++ / CMake** | `clangd`（后台索引 + `clang-tidy`）, `neocmake` | `clang-format` |
| **Nix / Lua** | `nixd`, `lua_ls` | `nixfmt`, `stylua` |

### 5.3 诊断、补全与 LSP 按键
- **行内诊断**：前缀圆点 `●` + 下划线，多来源时自动标注来源（`source = "if_many"`）
- **补全与配对**：`blink.cmp`（自动弹出文档窗口 + 自动函数括号）+ `mini.pairs`
- **格式化开关**：保存自动格式化，提供 `:ToggleFormatter`（全局切换）与 `:ToggleFormatter!`（仅当前缓冲区切换）
- **LSP 快捷键**：
  - `gd`：跳转定义
  - `gr`：查看引用（Picker 预览）
  - `K`：查看悬浮文档
  - `<C-k>`（Normal / Insert）：查看函数签名帮助
  - `<C-j>`：跳转到下一条诊断并弹出详情（`[d` / `]d` 支持前后跳转）
  - `<leader>cr`：重命名符号
  - `<leader>ca`：代码修复动作（Code Action）

---

## 6. Agent 代码审查（Git & Diff）与 AI 上下文提取

### 6.1 代码审查快捷键
| 按键 | 功能 | 实现 |
| :--- | :--- | :--- |
| `<leader>gd` | 切换行内代码块增删对照 Overlay | `MiniDiff.toggle_overlay(0)` |
| `]c` / `[c` | 跳转到下/上一个变动块（兼容 Diff 视图） | `MiniDiff.goto_hunk` / 原生 `&diff` |
| `<leader>gh` | 暂存/应用当前光标处或选中的变动块 | `mini.diff` Hunk Apply |
| `<leader>dv` | 开启/关闭文件树级 Diff 审查（含 `+/-` 统计） | `codediff.nvim` (`:CodeDiff`) |
| `;g` | 浮动弹窗呼出 Lazygit | `Snacks.lazygit()` |
| `<leader>gb` | 浮窗查看当前行 Git Blame 提交详情 | `Snacks.git.blame_line()` |
| `<leader>gB` | 打开整个缓冲区的交互式 Git Blame 视图 | `gitsigns.blame()` |

### 6.2 AI 协作上下文复制快捷键
| 按键 | 模式 | 输出格式 |
| :--- | :--- | :--- |
| `<leader>yf` | Normal / Visual | 复制相对路径与行号（`src/main.rs:42` 或 `src/main.rs:10-25`） |
| `<leader>yp` | Normal | 复制当前文件绝对路径 |
| `<leader>ya` | Normal | 复制当前文件全部纯文本内容到系统剪贴板 |
| `<leader>j` | Normal | 在圆角浮动窗口中打开项目根目录 `package.json`（若无则回退查找 `Cargo.toml` / `pyproject.toml` / `flake.nix`） |
| `<leader>cc` | Normal | 复制整文件为带相对路径标题与语言标识的 Markdown 代码块（`### File: path` + ```` ```lang ... ``` ````） |
| `<leader>cc` | Visual | 复制带文件名与行号范围的 Markdown 代码块（```` ```lang title="path:start-end" ````） |
| `<leader>ce` | Normal / Visual | 抓取当前行（上下 6 行）或可视选区的全部 LSP 诊断，附带 Treesitter 外层函数/类/结构体签名与 `-->` 报错行标记的代码上下文（兼容多行诊断缩进） |
| `<leader>cE` | Normal | 按文件相对路径分组汇总当前工作区已加载 Buffer 的全部 `ERROR` 级别 LSP 诊断 |

---

## 7. Spec-driven 迭代工作流（喂给 AI 的提示词约定）

当需要演进配置时，直接向 AI Agent 描述现象或修改本文件：
1. 指定目标文件范围：`modules/home/nixvim/config/*.nix`，使用 Nixvim 26.11 原生模块语法（`lsp.servers`、`diagnostic.settings`、`plugins.*`）。
2. 修改后执行校验闭环：
   - 快速求值与静态检查：`nix flake check`
   - 独立沙盒试运行新 Neovim：`nix run .#nvim`
   - 正式应用到系统：`sudo darwin-rebuild switch --flake .#MacBook-Pro`（macOS）或 `sudo nixos-rebuild switch --flake .#wsl`（WSL）
