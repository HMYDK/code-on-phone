# 📱 Claude Code Phone Remote

在手机上远程控制电脑上的 Claude Code CLI，让你随时随地都能 Coding！

## 🎯 项目简介

本项目提供了一套完整的解决方案，让你可以通过手机上的 Termius 连接到电脑上的 Claude Code，实现随时随地的远程编程。

**工作原理：**
- 电脑端运行 tmux + Claude Code
- 使用 Tailscale 建立安全的私有网络
- 手机端通过 Termius SSH 连接

---

## 📋 前置要求

### 电脑端（macOS/Linux）
- [ ] 已安装 [Claude Code CLI](https://github.com/anthropics/claude-code)
- [ ] 有 Claude Code 的访问权限

### 手机端（iOS/Android）
- [ ] [Tailscale](https://tailscale.com/) - 用于建立安全网络
- [ ] [Termius](https://termius.com/) - SSH 客户端

---

## 🚀 快速开始

### 第一步：运行安装脚本

```bash
# 克隆项目
git clone https://github.com/hmydk/claude-code-phone-remote.git
cd claude-code-phone-remote

# 运行安装脚本
chmod +x install.sh
./install.sh
```

**安装选项：**
```bash
./install.sh --dry-run    # 预览将要执行的操作
./install.sh --force      # 强制重新安装（覆盖现有配置）
```

安装脚本会自动完成以下工作：
1. 安装 Homebrew（如果未安装）
2. 安装 tmux
3. 安装 Tailscale
4. 配置 SSH
5. 创建 `ccr` 多项目启动工具
6. 创建 tmux 配置文件
7. 安装自动补全（Bash/Zsh）

### 第二步：配置你的项目

安装完成后，配置你要管理的项目：

```bash
# 使用命令添加项目
ccr --add myproject ~/projects/myproject
ccr --add work ~/work/project

# 或直接编辑配置文件
vim ~/.ccr-projects
```

配置文件格式：
```
# 项目名=项目路径
myproject=/Users/username/projects/myproject
work=/Users/username/work/project
```

### 第三步：配置 Tailscale

1. 在电脑上启动 Tailscale：
   ```bash
   tailscale up
   ```

2. 在手机上安装并登录 Tailscale（使用相同的账号）

3. 获取电脑的 Tailscale IP：
   ```bash
   tailscale ip -4
   # 例如：100.x.x.x
   ```

### 第四步：启动并连接

**在电脑上启动项目：**
```bash
# 启动默认项目（home 目录）
ccr

# 启动指定项目
ccr myproject

# 列出所有配置的项目
ccr --list
```

**在手机上连接：**
1. 打开手机上的 Termius
2. 添加新主机：
   - **主机名**：电脑的 Tailscale IP（如 `100.x.x.x`）
   - **用户名**：你的电脑用户名
   - **密码/密钥**：你的 SSH 密码或密钥

3. 连接后运行：
   ```bash
   # 连接到已启动的项目会话
   ccr --connect myproject

   # 或使用别名
   cc-connect myproject
   ```

---

## 📦 多项目管理（ccr 命令）

本项目提供了强大的 `ccr` 命令来管理多个项目，每个项目都有独立的 tmux 会话。

### 命令用法

```bash
ccr [选项] [项目名称|路径]
```

### 常用命令

| 命令 | 说明 |
|------|------|
| `ccr` | 启动默认项目（home 目录） |
| `ccr myproject` | 启动名为 myproject 的项目 |
| `ccr /path/to/project` | 直接指定路径启动 |
| `ccr --list` / `ccr -l` | 列出所有配置的项目 |
| `ccr --add name /path` | 添加新项目到配置 |
| `ccr --remove name` | 从配置中删除项目 |
| `ccr --connect name` | 连接到指定项目的会话 |
| `ccr --sessions` / `ccr -s` | 列出所有 tmux 会话 |
| `ccr --kill name` / `ccr -k name` | 结束指定会话 |
| `ccr --update` / `ccr -u` | 检查并更新 ccr |
| `ccr --version` / `ccr -v` | 显示版本信息 |
| `ccr --help` / `ccr -h` | 显示帮助信息 |

### 自动补全

ccr 支持 Bash 和 Zsh 自动补全：

```bash
# 输入 ccr 后按 Tab 补全项目名
ccr my<Tab>
# 自动补全为: ccr myproject

# 补全选项
ccr --<Tab>
# 显示: --add --connect --help --kill --list --remove --sessions --update --version
```

### 示例流程

**场景1：同时处理多个项目**

```bash
# 在电脑上：启动两个项目
ccr project1    # 在项目1目录启动 Claude Code
# 按 Ctrl+a d 分离会话

ccr project2    # 在项目2目录启动 Claude Code
# 按 Ctrl+a d 分离会话

# 在手机上：连接到指定项目
ccr --connect project1    # 进入项目1
# 工作完成后按 Ctrl+a d 分离

ccr --connect project2    # 进入项目2
```

**场景2：快速切换项目**

```bash
# 列出所有项目
ccr --list

# 输出：
# 已配置的项目:
#
#   名称                  路径
#   --------------------  ------------------------------
#   default               ~
#   myapp                 /Users/me/projects/myapp
#   website               /Users/me/work/website

# 启动 myapp
ccr myapp
```

### 配置文件

项目配置存储在 `~/.ccr-projects`：

```
# ============================================
# Claude Code Phone Remote - 项目配置
# ============================================

# 默认项目（当不指定项目名称时使用）
default=~

# 我的项目
myapp=/Users/me/projects/myapp
website=/Users/me/work/website
tool=/Users/me/dev/tool
```

编辑此文件可以手动管理项目。

---

## 🔧 高级功能

### 日志系统

ccr 会自动记录操作日志到 `~/.ccr/logs/`：

```bash
# 查看今天的日志
cat ~/.ccr/logs/ccr-$(date +%Y%m%d).log

# 日志格式：[时间] [级别] 消息
# [2024-01-15 14:30:25] [INFO] 启动会话: claude-code-myapp, 目录: /Users/me/projects/myapp
```

### 备份管理

ccr 会自动备份配置文件：

```bash
# 备份存储在
ls ~/.ccr/backups/
# .tmux.conf.backup.20240115_143025
# .ccr-projects.backup.20240115_143025

# 只保留最近5个备份，旧的自动清理
```

### 更新 ccr

```bash
# 检查并更新到最新版本
ccr --update
```

### 卸载

```bash
# 卸载程序（保留配置）
./uninstall.sh

# 完全卸载（删除配置和备份）
./uninstall.sh --config --backups
```

---

## 🖥️ 电脑端详细配置

### 1. 手动安装 tmux

**macOS:**
```bash
brew install tmux
```

**Ubuntu/Debian:**
```bash
sudo apt update && sudo apt install tmux
```

**CentOS/RHEL/Fedora:**
```bash
sudo dnf install tmux    # Fedora/RHEL 8+
sudo yum install tmux    # CentOS/RHEL 7
```

**Arch Linux:**
```bash
sudo pacman -S tmux
```

### 2. 配置 tmux

安装脚本会自动创建优化的 `~/.tmux.conf`：

```bash
# 基础设置
set -g mouse on                    # 启用鼠标支持
set -g history-limit 50000         # 历史记录限制
set -g default-terminal "screen-256color"

# 前缀键改为 Ctrl+a（手机端更容易操作）
unbind C-b
set -g prefix C-a
bind C-a send-prefix

# 窗口切换
bind -n C-Left previous-window
bind -n C-Right next-window

# 窗格分割
bind | split-window -h
bind - split-window -v
```

### 3. 手动安装 ccr

如果你不想使用安装脚本，可以手动安装：

```bash
# 1. 复制 ccr 脚本
sudo cp bin/ccr /usr/local/bin/ccr
sudo chmod +x /usr/local/bin/ccr

# 2. 复制共享库
mkdir -p ~/.ccr/lib
cp lib/common.sh ~/.ccr/lib/common.sh

# 3. 创建配置文件
touch ~/.ccr-projects

# 4. 安装自动补全（可选）
# Bash
sudo cp completions/ccr.bash /etc/bash_completion.d/ccr
# Zsh
sudo cp completions/ccr.zsh /usr/local/share/zsh/site-functions/_ccr
```

---

## 📱 手机端详细配置

### Termius 设置优化

1. **键盘设置**：
   - 设置 → 键盘 → 启用 "专用键"
   - 添加常用按键：Ctrl, Tab, Esc, 方向键

2. **终端设置**：
   - 字体大小：14-16pt（根据手机屏幕调整）
   - 配色方案：选择高对比度主题（推荐 Dracula 或 Monokai）

3. **快捷命令**（可选）：
   - 添加快捷命令：`ccr --connect myproject`
   - 这样点击即可快速连接

---

## 🎮 使用指南

### tmux 常用快捷键

| 快捷键 | 功能 |
|--------|------|
| `Ctrl+a` `c` | 创建新窗口 |
| `Ctrl+a` `n` | 下一个窗口 |
| `Ctrl+a` `p` | 上一个窗口 |
| `Ctrl+a` `d` | 分离会话（后台运行） |
| `Ctrl+a` `[` | 滚动模式（可用方向键翻页） |
| `Ctrl+a` `:` | 命令模式 |
| `Ctrl+a` `r` | 重新加载配置 |
| `Ctrl+a` `Ctrl+t` | 显示 Tailscale IP |

### Claude Code 快捷键

| 快捷键 | 功能 |
|--------|------|
| `Ctrl+c` | 中断当前操作 |
| `Ctrl+d` | 退出 Claude Code |
| `Ctrl+l` | 清屏 |
| `/help` | 查看 Claude Code 帮助 |

---

## 🔧 故障排除

### 连接问题

**Q: 手机无法连接到电脑**
- 确认电脑和手机都连接到同一个 Tailscale 网络
- 检查电脑的防火墙设置，允许 SSH 连接（端口 22）
- 在电脑上测试：`tailscale ping <手机IP>`
- 检查日志：`cat ~/.ccr/logs/ccr-$(date +%Y%m%d).log`

**Q: tmux 会话丢失**
- 检查 tmux 是否正在运行：`tmux ls`
- 重新连接：`tmux attach -t claude-code`
- 查看所有会话：`ccr --sessions`

**Q: ccr 命令找不到**
- 检查安装：`which ccr`
- 重新加载 shell 配置：`source ~/.zshrc` 或 `source ~/.bashrc`
- 重新安装：`./install.sh --force`

### 性能问题

**Q: 连接速度慢**
- 确保手机和电脑的网络稳定
- 尝试降低 Termius 的终端刷新率
- 关闭不必要的 tmux 窗口
- 使用 Tailscale 的 DERP 中继检查连接质量

**Q: 终端显示异常**
- 在 Termius 中调整终端类型为 `xterm-256color`
- 检查 tmux 的 TERM 设置：`echo $TERM`
- 重新加载 tmux 配置：`Ctrl+a r`

### 其他问题

**Q: 如何查看详细日志？**
```bash
# 查看当天日志
cat ~/.ccr/logs/ccr-$(date +%Y%m%d).log

# 查看所有日志
ls -la ~/.ccr/logs/
```

**Q: 如何恢复之前的配置？**
```bash
# 查看备份
ls ~/.ccr/backups/

# 恢复备份
cp ~/.ccr/backups/.tmux.conf.backup.XXXX ~/.tmux.conf
cp ~/.ccr/backups/.ccr-projects.backup.XXXX ~/.ccr-projects
```

---

## 💡 进阶技巧

### 1. 多设备同步

可以在多台电脑上设置，使用不同的 tmux 会话名：

```bash
# 电脑1
ccr --add macbook ~/projects

# 电脑2
ccr --add desktop ~/projects
```

### 2. 自动启动服务

让 tmux + Claude Code 在开机时自动启动：

**macOS (使用 launchd):**
```bash
# 创建启动项
mkdir -p ~/Library/LaunchAgents
cat > ~/Library/LaunchAgents/com.user.claude-code.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.claude-code</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/local/bin/ccr</string>
        <string>myproject</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
</dict>
</plist>
EOF

# 加载启动项
launchctl load ~/Library/LaunchAgents/com.user.claude-code.plist
```

### 3. 安全建议

- 使用 SSH 密钥而不是密码登录
- 启用 Tailscale 的 ACL 限制访问
- 定期更新 Tailscale 和 Claude Code
- 查看日志检查异常访问：`~/.ccr/logs/`

---

## 📁 项目结构

```
.
├── bin/
│   └── ccr                 # 主命令脚本
├── lib/
│   └── common.sh           # 共享库（日志、重试等）
├── completions/
│   ├── ccr.bash           # Bash 自动补全
│   └── ccr.zsh            # Zsh 自动补全
├── install.sh             # 安装脚本
├── uninstall.sh           # 卸载脚本
├── README.md              # 说明文档
└── LICENSE                # 许可证
```

---

## 📱 推荐手机配件

- **蓝牙键盘**：提升打字效率
- **折叠支架**：更好的观看角度
- **手机壳带支架**：便携且实用

---

## 🤝 贡献

欢迎提交 Issue 和 PR！

---

## 📄 许可证

MIT License

---

## 🙏 致谢

- [Anthropic](https://www.anthropic.com/) - Claude Code
- [Tailscale](https://tailscale.com/) - 安全的私有网络
- [Termius](https://termius.com/) - 优秀的 SSH 客户端
- [tmux](https://github.com/tmux/tmux) - 终端复用器
