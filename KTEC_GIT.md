# ⚡ Ktec-Git: Next-Generation Unified Git Suite for Neovim

> **A native, blazingly fast, all-in-one Git interface designed to surpass VS Code GitLens, LazyGit, and Neogit.**

`ktec-git` is a modular Git interface built specifically for Neovim (v0.10+). It unifies staging, diff inspection, conventional commits, branch management, real-time GitLens line blame, remote permalinks, and interactive 3-way merge conflict resolution into a cohesive, keyboard-driven floating TUI.

---

## 🌟 Why Ktec-Git?

| Feature | VS Code (GitLens) | LazyGit (TUI) | Neogit | **Ktec-Git** |
| :--- | :---: | :---: | :---: | :---: |
| **Native Integration** | ❌ (Electron) | ❌ (External shell popup) | ⚠️ (Buffer hijack) | ✅ **100% Native Lua Floating TUI** |
| **Startup Overhead** | High (~2-4s) | Medium (~300ms subprocess) | Medium | ⚡ **< 5ms Zero-Lag Lazy Load** |
| **Live Diff Preview** | Basic split | Terminal ansi diff | Side buffer | ✅ **Real-time Extmark Split Preview** |
| **Hunk & Visual Line Staging** | GUI buttons | Keyboard | Keyboard | ✅ **Single-key hunk (`s`) & visual lines** |
| **Word / Token Diff** | Inline plugin | None | Addon | ✅ **Instant token mismatch highlight (`w`)** |
| **Conventional Commit Modal** | Extension | Manual prompt | Magit menu | ✅ **Guided type select + 50/72 char guard** |
| **Branch Manager** | Dropdown | Tree view | Menu | ✅ **Visual HEAD, ahead/behind badges, merge/rename** |
| **GitLens Ghost Blame** | Proprietary | ❌ None | ❌ None | ✅ **Subtle debounced EOL virtual text** |
| **Blame Inspector Card** | Hover popup | ❌ None | ❌ None | ✅ **Rich floating card with full diffstat (`<leader>ghb`)** |
| **Remote Permalinks** | Browser extension | ❌ None | ❌ None | ✅ **Instant GitHub/GitLab permalink (`<leader>gy` / `<leader>go`)** |
| **3-Way Conflict Resolver** | CodeLens buttons | ❌ None | ❌ None | ✅ **Visual inline badges + single-key resolution (`o`/`t`/`b`)** |
| **Action Palette Cheat Sheet** | Cmd Palette | `?` screen | `?` popup | ✅ **Responsive multi-row footer + `?` Cheat Sheet** |

---

## 📂 Architecture

`ktec-git` is engineered with clean separation between the asynchronous Git process engine and the visual UI framework:

```
lua/ktec-git/
├── init.lua                 # Main module entry, public APIs, and user commands
├── config.lua               # User options and default settings
├── git.lua                  # Unified Git backend facade
├── ui.lua                   # UI framework facade and action bar renderer
│
├── git/                     # Core Asynchronous Git Backend
│   ├── runner.lua           # Non-blocking vim.system process runner with cwd sanity
│   ├── status.lua           # Porcelain v1 status parser (staged, unstaged, untracked)
│   ├── diff.lua             # Unified diff parser, patch generator, and line staging
│   ├── branch.lua           # Branch listing, ahead/behind tracking, checkout, merge, rename
│   ├── stash.lua            # Git stash parser and inspection
│   ├── log.lua              # Structured commit log parser and commit show
│   ├── blame.lua            # Porcelain blame parser with relative time calculations
│   ├── remote.lua           # Remote URL normalizer (SSH/HTTPS) and permalink builder
│   └── actions.lua          # Staging, discarding, push, pull, and commit mutations
│
├── ui/                      # Floating Window & Extmark Engine
│   ├── highlights.lua       # Dynamic color palette matching current colorscheme
│   ├── window.lua           # Responsive floating window manager with rounded borders
│   ├── renderer.lua         # Virtual buffer engine with extmarks and badges
│   ├── navigator.lua        # Item cursor tracking and boundary navigation
│   └── layout.lua           # Dual-pane synchronized split layout (List + Preview)
│
├── views/                   # Interactive User Views
│   ├── status.lua           # Unified Status Dashboard
│   ├── diff.lua             # Interactive Hunk & Inline Diff Studio
│   ├── commit.lua           # Conventional Commit Assistant with character guard
│   ├── branch.lua           # Branch & Remote Manager
│   ├── conflict.lua         # Visual 3-Way Merge Conflict Resolver
│   └── help.lua             # Quick Actions & Keymaps Cheat Sheet Palette
│
└── gitlens/                 # VS Code GitLens Emulation Engine
    ├── blame.lua            # Real-time debounced inline ghost blame and inspect card
    └── remote.lua           # Permalinks clipboard copy and system browser opener
```

---

## 🚀 Quick Start & Keymaps

### 1. Global Shortcuts

| Shortcut | Command | Action |
| :--- | :--- | :--- |
| `<leader>gg` | `:KtecGit` | **Open Unified Status Dashboard** |
| `<leader>gd` | `:KtecGitDiff` | **Open Hunk & Inline Diff Studio** (current file) |
| `<leader>gc` | `:KtecGitCommit` | **Open Conventional Commit Assistant** |
| `<leader>gb` | `:KtecGitBranch` | **Open Branch & Remote Manager** |
| `<leader>ghb` | `:KtecGitBlame` | **Inspect Blame Card** on active line |
| `<leader>ghB` | `:KtecGitBlameToggle` | **Toggle Inline Ghost Blame** on/off |
| `<leader>gy` | `:KtecGitCopy` | **Copy GitHub/GitLab Permalink** to clipboard |
| `<leader>go` | `:KtecGitBrowse` | **Open Permalink** in default web browser |
| `<leader>g?` | `:KtecGitHelp` | **Open Quick Actions Cheat Sheet** |

---

### 2. Status Dashboard (`<leader>gg`)

When opening the dashboard, a synchronized dual-pane window appears:
- **Left Pane**: Working Tree Status (Staged, Unstaged, Untracked, Recent Commits, Stashes).
- **Right Pane**: Live Diff Preview updating automatically as your cursor moves.

| Keymap | Action |
| :--- | :--- |
| `j` / `k` | Navigate items |
| `<Tab>` | Switch focus between Left (List) and Right (Preview) pane |
| `s` | **Stage** highlighted file or section |
| `u` | **Unstage** highlighted file or section |
| `a` | **Stage All** modified and untracked files |
| `U` | **Unstage All** staged changes |
| `X` | **Discard Changes** permanently (with confirmation prompt) |
| `d` / `<CR>` | **Open Diff Studio** for highlighted file |
| `c` | **Open Commit Assistant** |
| `b` | **Open Branch Manager** |
| `P` | **Push** to upstream remote |
| `p` | **Pull** with rebase from upstream |
| `r` | **Refresh** dashboard state |
| `?` | **Toggle Action Cheat Sheet** |
| `q` / `<Esc>` | **Close** dashboard |

---

### 3. Hunk & Inline Diff Studio (`<leader>gd`)

Diff Studio offers granular staging control without ever leaving the buffer:
- **Bracket Jumps (`]h` / `[h`)**: Jump instantly between diff hunks.
- **Single Hunk Staging (`s`)**: Stages only the hunk under your cursor using dynamically generated Git patches.
- **Partial Line Staging (Visual `s`)**: Highlight specific lines in visual mode and press `s` to stage **only those lines**!
- **Word / Token Diff (`w`)**: Highlights exact intra-line character changes with high-contrast tokens.
- **Hunk Discard (`X`)**: Reverts the hunk under the cursor with confirmation.

---

### 4. Conventional Commit Assistant (`<leader>gc`)

Designed to enforce clean, readable commit histories:
- **Type Selection**: Choose from standard conventional types (`feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `chore`, etc.).
- **Live Character Counter**: Color-coded length guard (green under 50 chars, yellow warning under 72 chars, red alert above 72 chars).
- **Amend Toggle (`<C-a>`)**: Automatically pulls previous commit message for editing.
- **Execution Shortcuts**:
  - `<C-CR>` / `<C-s>`: Execute commit.
  - `<C-p>`: Execute commit and push immediately to remote!
  - `<Esc>` / `q`: Cancel commit.

---

### 5. Branch & Remote Manager (`<leader>gb`)

A visual overview of local and remote branches:
- Identifies active branch with `* (HEAD)`.
- Displays tracking status badges (`↑2 ↓1` ahead/behind).
- Displays last commit summary for each branch.
- **Actions**:
  - `<CR>`: Checkout highlighted branch.
  - `n`: Create new branch (prompting for name and switching automatically).
  - `m`: Merge highlighted branch into current `HEAD`.
  - `r`: Rename highlighted local branch.
  - `d`: Delete branch safely.
  - `D`: Force delete unmerged branch.

---

### 6. GitLens Engine & Remote Links

#### Inline Ghost Blame
Real-time virtual text appears at the end of the active line after a 300ms idle delay:
```
local r = require("ktec-git.ui")   󰊢 kennedykalawa • 2 hours ago • setup ktec-git directory structure
```

#### Blame Inspector Card (`<leader>ghb`)
Press `<leader>ghb` on any line to open a floating inspector displaying:
- Commit SHA and short hash
- Author and committer names + email addresses
- Full commit date and relative timestamp
- Full multi-line commit message
- Diffstat summary (e.g. `3 files changed, 280 insertions(+)`)
- `y`: Copy commit SHA
- `o`: Jump into Diff Studio for this commit

#### Remote Permalinks (`<leader>gy` & `<leader>go`)
Supports GitHub, GitLab, and Bitbucket.
In visual mode, select lines 20-35 and press `<leader>gy`:
```
Copied permalink: https://github.com/user/repo/blob/a1b2c3d/src/main.lua#L20-L35
```
Press `<leader>go` to open that exact line range directly in your browser.

---

### 7. Visual 3-Way Merge Conflict Resolver

When git conflicts occur, `ktec-git` automatically decorates the conflict markers:
```
<<<<<<< HEAD                                      [o] Keep Ours (Current Change)
our code changes
=======                                           [b] Keep Both
their code changes
>>>>>>> feature-branch                            [t] Keep Theirs (Incoming Change)
```

- `]x` / `[x`: Jump to next / previous conflict block.
- `o` or `<leader>gco`: Keep Ours.
- `t` or `<leader>gct`: Keep Theirs.
- `b` or `<leader>gcb`: Keep Both.
- `0` or `<leader>gc0`: Keep None (remove block).

---

## ⚙️ Configuration & Customization

Add to your Neovim configuration (e.g. `lua/Ktec/plugins/gitstuff.lua`):

```lua
require("ktec-git").setup({
    blame = {
        enabled = true,        -- Enable inline ghost blame
        delay = 300,           -- Debounce delay in milliseconds
        hl_group = "Comment",  -- Highlight group for blame text
        format = "   󰊢 %s • %s • %s", -- author, relative time, summary
    },
    ui = {
        border = "rounded",    -- "rounded" | "single" | "double" | "solid"
        width_ratio = 0.90,    -- Dashboard screen width percentage
        height_ratio = 0.84,   -- Dashboard screen height percentage
    },
})
```

---

## 🛠️ Diagnostics & Help

- `:checkhealth ktec-git`
- `:help ktec-git`
- Press `?` in any view to view the live Action Palette.
