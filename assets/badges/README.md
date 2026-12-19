# 本地静态徽章维护说明

本目录存放主页 [README.md](../../README.md) 使用的所有**静态技术栈 / 硬件栈徽章 SVG**，避免外链限流或第三方反代波动。

> 注：需要实时跳动的数据徽章（如 Modrinth 下载量、GitHub Stars）保留在根目录 `README.md` 中走 `img.shields.io` 外链，不放本目录。

## 文件说明

- `badges.json`：所有静态徽章的配置清单（名称、文字、颜色、图标名、来源）。
- `fetch-badges.ps1`：PowerShell 拉取脚本。默认优先从 `img.shields.io` 获取；如果指定了 `logo` 但 Simple Icons 未收录（如 Windows / VS Code / Minecraft），会自动回退到 `custom-icon-badges.demolab.com`。
- `*.svg`：生成并保存在本地的最终徽章文件。

---

## 日常增删改操作

### 方式一：通过清单维护（推荐，方便后续统一换风格）

1. 打开 `badges.json`，新增或修改一条配置，例如新增 `Rust`：
   ```json
   {
     "name": "rust",
     "label": "",
     "message": "Rust",
     "color": "DEA584",
     "logo": "rust",
     "logoColor": "black"
   }
   ```
   - `label`：左侧灰底文字，留空 `""` 则为单色块徽章。
   - `message`：主文字内容。
   - `color`：十六进制颜色（不带 `#`）。
   - `logo`：图标名称（可从下方直链网页查）。
   - `source`：可选 `"auto"`（默认，自动回退） / `"shields"` / `"custom"`。

2. 在本目录打开终端运行：
   ```powershell
   # 仅拉取新增（尚未生成 svg）的徽章
   powershell -ExecutionPolicy Bypass -File .\fetch-badges.ps1

   # 如果修改了已有徽章的颜色或文案，只重拉指定几枚：
   powershell -ExecutionPolicy Bypass -File .\fetch-badges.ps1 -Only rust,windows -Force

   # 如果想把全部徽章统一切换为 flat-square 或 for-the-badge：
   powershell -ExecutionPolicy Bypass -File .\fetch-badges.ps1 -Style flat-square -Force
   ```

3. 在根目录 `README.md` 中引用：
   ```markdown
   ![Rust](assets/badges/rust.svg)
   ```

### 方式二：一行命令临时生成单枚徽章

不想改 `badges.json` 时，可直接传参生成：
```powershell
powershell -ExecutionPolicy Bypass -File .\fetch-badges.ps1 -Name rust -Message "Rust" -Color "DEA584" -Logo "rust" -LogoColor "black"
```
脚本会自动保存 `rust.svg` 并打印可直接粘贴到 `README.md` 的 Markdown 语句。

### 删除徽章

直接删除根目录 `README.md` 里的引用、删掉对应的 `*.svg` 文件，以及 `badges.json` 里对应条目即可。

---

## 查图标与配色的直链网页

- **Simple Icons（主图标库，查 `logo` 名称和品牌色值）**：<https://simpleicons.org/>
- **Custom Icon Badges 图标列表（查微软系等补全图标，如 `windows11`、`vsc`、`minecraft`）**：<https://github.com/DenverCoder1/custom-icon-badges#available-icons>
- **Shields.io 在线实时预览生成器**：<https://shields.io/badges/static-badge>
