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
git clone https://github.com/yourusername/claude-code-phone-remote.git
cd claude-code-phone-remote

# 运行安装脚本
chmod +x install.sh
./install.sh
```

安装脚本会自动完成以下工作：
1. 安装 Homebrew（如果未安装）
2. 安装 tmux
3. 安装 Tailscale
4. 配置 SSH
5. 创建 tmux + Claude Code 启动脚本

### 第二步：配置 Tailscale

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

### 第三步：手机连接

1. 打开手机上的 Termius
2. 添加新主机：
   - **主机名**：电脑的 Tailscale IP（如 `100.x.x.x`）
   - **用户名**：你的电脑用户名
   - **密码/密钥**：你的 SSH 密码或密钥

3. 连接后运行：
   ```bash
   ccr  # 或 claude-code-remote
   ```

---

## 📖 详细安装指南

### 电脑端详细配置

#### 1. 手动安装 tmux

**macOS:**
```bash
brew install tmux
```

**Ubuntu/Debian:**
```bash
sudo apt update && sudo apt install tmux
```

**CentOS/RHEL:**
```bash
sudo yum install tmux
```

#### 2. 配置 tmux

创建配置文件：

```bash
cat > ~/.tmux.conf << 'EOF'
# 基础设置
set -g mouse on
set -g history-limit 10000

# 便于手机操作的快捷键
# Ctrl+a 作为前缀键（比 Ctrl+b 更容易在手机上按）
unbind C-b
set -g prefix C-a
bind C-a send-prefix

# 窗口切换（滑动友好）
bind -n C-Left previous-window
bind -n C-Right next-window

# 状态栏设置
set -g status-bg colour235
set -g status-fg colour136
set -g status-left "#[fg=green]#H"
set -g status-right "#[fg=yellow]%H:%M"
EOF
```

#### 3. 创建启动脚本

```bash
# 添加到 ~/.zshrc 或 ~/.bashrc
alias ccr='tmux new-session -A -s claude-code -c ~ "claude"'
alias claude-code-remote='ccr'
```

然后重新加载：
```bash
source ~/.zshrc  # 或 source ~/.bashrc
```

### 手机端详细配置

#### Termius 设置优化

1. **键盘设置**：
   - 设置 → 键盘 → 启用 "专用键"
   - 添加常用按键：Ctrl, Tab, Esc, 方向键

2. **终端设置**：
   - 字体大小：14-16pt（根据手机屏幕调整）
   - 配色方案：选择高对比度主题（推荐 Dracula 或 Monokai）

3. **快捷命令**（可选）：
   - 添加快捷命令：`ccr`
   - 这样点击即可启动 Claude Code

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

### Claude Code 快捷键

| 快捷键 | 功能 |
|--------|------|
| `Ctrl+c` | 中断当前操作 |
| `Ctrl+d` | 退出 Claude Code |
| `Ctrl+l` | 清屏 |

### 工作流程示例

```bash
# 1. 在电脑上启动（可选，可以保持后台运行）
ccr

# 2. 在手机上打开 Termius 连接

# 3. 连接到已有会话
tmux attach -t claude-code

# 4. 开始使用 Claude Code！
```

---

## 🔧 故障排除

### 连接问题

**Q: 手机无法连接到电脑**
- 确认电脑和手机都连接到同一个 Tailscale 网络
- 检查电脑的防火墙设置，允许 SSH 连接（端口 22）
- 在电脑上测试：`tailscale ping <手机IP>`

**Q: tmux 会话丢失**
- 检查 tmux 是否正在运行：`tmux ls`
- 重新连接：`tmux attach -t claude-code`

### 性能问题

**Q: 连接速度慢**
- 确保手机和电脑的网络稳定
- 尝试降低 Termius 的终端刷新率
- 关闭不必要的 tmux 窗口

**Q: 终端显示异常**
- 在 Termius 中调整终端类型为 `xterm-256color`
- 检查 tmux 的 TERM 设置：`echo $TERM`

---

## 💡 进阶技巧

### 1. 多设备同步

可以在多台电脑上设置，使用不同的 tmux 会话名：

```bash
# 电脑1
tmux new-session -A -s claude-code-macbook

# 电脑2
tmux new-session -A -s claude-code-desktop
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
        <string>/usr/local/bin/tmux</string>
        <string>new-session</string>
        <string>-d</string>
        <string>-s</string>
        <string>claude-code</string>
        <string>-c</string>
        <string>/Users/YOUR_USERNAME</string>
        <string>claude</string>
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
