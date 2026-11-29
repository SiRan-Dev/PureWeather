# Windows + WSL 开发 iOS 应用（xtool 完整指南）

> 适用环境：Windows 11 + WSL2（Ubuntu 24.04）+ Swift 6.4 + xtool 1.24
>
> 当前验证可用的方案：**iPhone 留在 Windows，WSL 通过 Apple Devices 的 27015 端口与手机通信**。这比 usbipd 直通稳定，不会卡在 `[Connecting]`。

---

## 一、每次开始开发（装好之后只看这一节）

### 30 秒版

Windows 上：

1. 打开 **Apple Devices**（Microsoft Store 安装）。
2. 用 USB 连接 iPhone，解锁，点「信任」。

WSL 里：

3. 打开 Ubuntu 终端。
4. 只连接设备（不安装、不指定项目）：

```bash
iosconnect
```

看到 “iPhone 已连接” 就行。

要开发某个项目时，再进入项目目录构建安装：

```bash
cd ~/你的项目
iosdev
```

如果 `iosconnect` / `iosdev` 提示 command not found，先执行 `source ~/.bashrc`。
如果提示找不到设备，先跑 `ideviceinfo | head`；不行再跑 `~/check-usbmux.sh`。

> `iosdev` 只在“要把新代码装到手机”时运行。只是打开已经装好的 App，直接点手机图标即可，不用跑命令；没改代码也不需要重复安装。
>
> `xtool dev` 是增量构建，没改代码时通常一两秒就完成，但它仍会重新安装一次——这是把新二进制送到手机的方式。xtool 1.24 没有真机热重载，所以每次代码改动都要走一遍“构建 → 签名 → 安装”。
>
> 想在终端里启动已安装的 App，可以用 `xtool launch <bundle-id>`；免费账号的 bundle ID 可能带 `XTL-xxxx.` 前缀。

### 和 AI 一起开发

1. 项目根目录放 `AGENTS.md`（`newios` 或 `~/init-ios-agents.sh` 会自动放好）。
2. 在 WSL 里启动 Claude Code（或 VS Code Remote WSL + AI 扩展），进入项目目录。
3. 直接说任务，例如：“做一个待办列表，数据存本地，装到手机，完成后截图给我看。”
4. AI 会自己读 `AGENTS.md`，运行 `iosdev` / `xtool dev`，看错误、改代码、再装；UI 用 `idevicescreenshot`，日志用 `idevicesyslog`。

你不需要每次重复“我用的是 xtool、没有 Mac、设备怎么连”，这些都在 `AGENTS.md` 里。

### 连接脚本（不安装）

把下面内容保存成 `~/iosconnect.sh`：

```bash
cat > ~/iosconnect.sh <<'EOF'
#!/usr/bin/env bash
set -e
export USBMUXD_SOCKET_ADDRESS="${USBMUXD_SOCKET_ADDRESS:-127.0.0.1:27015}"
if ! timeout 5 ideviceinfo >/dev/null 2>&1; then
  echo "iPhone 未连接。请确认："
  echo "  1. Windows 上 Apple Devices 已打开"
  echo "  2. iPhone 用 USB 连接，并已解锁、点过信任"
  exit 1
fi
echo "iPhone 已连接："
ideviceinfo | grep -E 'DeviceName|ProductType|ProductVersion|SerialNumber' | head -4 || true
EOF
chmod +x ~/iosconnect.sh
grep -q 'USBMUXD_SOCKET_ADDRESS' ~/.bashrc || echo 'export USBMUXD_SOCKET_ADDRESS="127.0.0.1:27015"' >> ~/.bashrc
grep -q 'alias iosconnect=' ~/.bashrc || echo 'alias iosconnect="$HOME/iosconnect.sh"' >> ~/.bashrc
source ~/.bashrc
```

以后进入 Ubuntu，只需要：

```bash
iosconnect
```

它只检查连接，不构建、不安装、不碰任何项目。

### 不想每次打开 Apple Devices

Apple Devices 只是界面；真正提供 27015 端口的是 Windows 服务 **Apple Mobile Device Service**。把它设为自动启动，以后插上 iPhone 就行，不用打开 App。

管理员 PowerShell：

```powershell
Get-Service "Apple Mobile Device Service"
Set-Service "Apple Mobile Device Service" -StartupType Automatic
Start-Service "Apple Mobile Device Service"
netstat -ano | findstr 27015
```

最后一条应看到 `127.0.0.1:27015` 处于 `LISTENING`。然后关掉 Apple Devices，在 WSL 里跑 `iosconnect`；能读到设备就说明不再需要打开 App。

如果 `Get-Service` 找不到这个服务，先打开一次 Apple Devices 让它完成安装，再重试。如果服务启动失败，检查第三方安全软件，或按 Apple 官方支持文档重启 AMDS。

注意：iPhone 仍然需要解锁；iOS 在锁屏/USB 限制模式下可能拒绝数据访问。

### 构建安装脚本（按项目）

把下面内容保存成 `~/iosdev.sh`：

```bash
cat > ~/iosdev.sh <<'EOF'
#!/usr/bin/env bash
set -e
export USBMUXD_SOCKET_ADDRESS="${USBMUXD_SOCKET_ADDRESS:-127.0.0.1:27015}"
if ! timeout 5 ideviceinfo >/dev/null 2>&1; then
  echo "iPhone 未连接。请确认："
  echo "  1. Windows 上 Apple Devices 已打开"
  echo "  2. iPhone 用 USB 连接，并已解锁、点过信任"
  exit 1
fi
cd "${1:-$PWD}"
if [ ! -f xtool.yml ]; then
  echo "这里不是 xtool 项目（找不到 xtool.yml）：$PWD"
  exit 1
fi
exec xtool dev
EOF
chmod +x ~/iosdev.sh
```

以后在项目目录里直接：

```bash
iosdev              # 当前项目
iosdev ~/MyApp      # 指定其他项目
iosdev .            # 当前目录
```

想加别名：

```bash
grep -q 'alias iosdev=' ~/.bashrc || echo 'alias iosdev="$HOME/iosdev.sh"' >> ~/.bashrc
source ~/.bashrc
```

### 第一次运行才需要做的事

- iPhone 上点「信任此电脑」，输入锁屏密码。
- 打开开发者模式：设置 → 隐私与安全性 → 开发者模式，按提示重启。
- 第一次启动 App 如果提示不受信任：设置 → 通用 → VPN 与设备管理 → 你的 Apple ID → 信任。
- 免费 Apple ID 的签名 7 天过期，到期重新 `iosdev` / `xtool dev` 即可。

---

## 二、首次安装

### 1. 安装 WSL + Ubuntu 到 D:\WSL

管理员 PowerShell：

```powershell
wsl --version
```

已安装就先 `wsl --update`；没安装则跳过更新，直接执行：

```powershell
wsl --install -d Ubuntu-24.04 --location D:\WSL\Ubuntu --no-launch
```

需要重启就重启。然后启动 Ubuntu 并创建 Linux 用户：

```powershell
wsl -d Ubuntu-24.04
```

确认：

```powershell
wsl -l -v
dir D:\WSL\Ubuntu
```

应看到 VERSION 为 2，以及 `ext4.vhdx`。WSL 程序本身在 C 盘，但发行版磁盘在 D 盘，占空间的大头已经迁走。

如果 `--location` 不识别，先 `wsl --update`；仍不行就用 export/import：

```powershell
wsl --export Ubuntu-24.04 D:\ubuntu-backup.tar
wsl --unregister Ubuntu-24.04
wsl --import Ubuntu-24.04 D:\WSL\Ubuntu D:\ubuntu-backup.tar --version 2
```

import 后默认用户是 root，需要在 `/etc/wsl.conf` 写 `[user] default=你的用户名`，再 `wsl --shutdown`。

### 2. Ubuntu 基础环境

在 Ubuntu 终端里：

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl unzip zip usbmuxd libimobiledevice-utils libncurses6 build-essential
```

这几个包分别解决：

- `libncurses6`：`swift: error while loading shared libraries: libncurses.so.6`
- `build-essential`：`crtbeginS.o`、`-lgcc`、`libc not found` 等链接问题
- `zip`：xtool 打包时报 `Executable "zip" is not found`
- `usbmuxd`、`libimobiledevice-utils`：USB 直通方案和 `ideviceinfo` 需要

可选：换国内 apt 源（Ubuntu 24.04 是 DEB822 格式，文件是 `/etc/apt/sources.list.d/ubuntu.sources`，不是老的 `sources.list`）：

```bash
sudo cp /etc/apt/sources.list.d/ubuntu.sources /root/ubuntu.sources.bak
sudo sed -i 's@//.*archive.ubuntu.com@//mirrors.aliyun.com@g' /etc/apt/sources.list.d/ubuntu.sources
sudo sed -i 's/security.ubuntu.com/mirrors.aliyun.com/g' /etc/apt/sources.list.d/ubuntu.sources
sudo sed -i 's/http:/https:/g' /etc/apt/sources.list.d/ubuntu.sources
sudo apt update
```

把 `mirrors.aliyun.com` 换成 `mirrors.ustc.edu.cn`、`mirrors.tuna.tsinghua.edu.cn` 或 `repo.huaweicloud.com` 也可以。备份不要放在 `sources.list.d` 里，否则 apt 会提示 `Ignoring file ... invalid filename extension`。

开启 systemd（让 usbmuxd 能作为服务启动）：

```bash
sudo tee /etc/wsl.conf >/dev/null <<'EOF'
[boot]
systemd=true
EOF
```

回 PowerShell 执行 `wsl --shutdown`，等几秒再进入 Ubuntu，然后：

```bash
sudo systemctl enable --now usbmuxd
```

### 3. 安装 Swift 6.4

```bash
curl -O https://download.swift.org/swiftly/linux/swiftly-$(uname -m).tar.gz
tar zxf swiftly-$(uname -m).tar.gz
./swiftly init --quiet-shell-followup
. "${SWIFTLY_HOME_DIR:-$HOME/.local/share/swiftly}/env.sh"
hash -r
swiftly install 6.4.3
swiftly use 6.4.3
swift --version
```

应输出 Swift 6.4.x。如果 `swiftly install 6.4.3` 找不到版本，用 `swiftly install latest`。

项目要放在 WSL 家目录（如 `~/Hello`），不要放在 `/mnt/c` 或 `/mnt/d` 下构建，否则很慢且可能有权限问题。

### 4. 下载 Xcode.xip

浏览器登录 <https://developer.apple.com/download/all/?q=Xcode>，下载文档当前要求的版本（目前是 Xcode 27.1）。文件有十几 GB，保存到比如：

```text
D:\Downloads\Xcode_27.1.xip
```

不需要安装或打开它，xtool 只提取里面的 iOS SDK。WSL 里的路径是 `/mnt/d/Downloads/Xcode_27.1.xip`。

如果不确定文件在哪：

```bash
ls -lh /mnt/d/Downloads/ | grep -i xcode
ls -lh /mnt/c/Users/*/Downloads/ | grep -i xcode
find /mnt/c/Users /mnt/d -maxdepth 4 -iname 'Xcode*.xip*' 2>/dev/null
```

文件应有十几 GB。如果只有几 KB，是网页或错误页；如果文件名带 `.crdownload` / `.part`，说明还没下完。

### 5. 安装 xtool

```bash
cd ~
curl -fL "https://github.com/xtool-org/xtool/releases/latest/download/xtool-$(uname -m).AppImage" -o xtool
chmod +x xtool
sudo mv xtool /usr/local/bin/
xtool --help
```

如果报 `libfuse.so.2` 相关错误：

```bash
sudo apt install -y libfuse2t64   # Ubuntu 24.04
# 或 sudo apt install -y libfuse2         # Ubuntu 22.04
```

实在不行可以用 `xtool --appimage-extract-and-run` 代替直接运行。

### 6. 登录 Apple ID

建议用小号，不要用主力 Apple ID。密码登录会模拟一台虚拟 Mac，Apple 的设备列表里会多出一台 MacBook Pro。

```bash
xtool setup
```

登录方式：

- `0` API Key：有付费 Apple Developer Program（99 美元/年）时选这个，走公开 API，完全绕过 2FA，也不会产生虚拟 Mac。
- `1` Password：只有免费 Apple ID 时选这个，走私有 API。

输入 Apple ID、密码后会要求 `Code:` 验证码。

#### 收不到验证码怎么办

1. 先看 iPhone 屏幕或锁屏：如果 iPhone 登录了同一个 Apple ID，xtool 发起登录时手机上会弹出登录请求，点「允许」就能看到 6 位验证码。
2. 如果用的是备用号，iPhone 可能没登录它。在 iPhone 上添加：设置 → App → 邮件 → 邮件账户 → 添加账户。添加后这台 iPhone 就成为该账号的受信任设备。
3. 手动生成：设置 → [你的名字] → 登录与安全性 → 双重认证 → 获取验证码（部分 iOS 版本没有这个入口）。
4. 网页触发：让 xtool 停在 `Code:`，电脑浏览器打开 <https://account.apple.com/>，用同一个 Apple ID 登录；iPhone 弹出验证码后记下来，不要填网页，直接填给 xtool。
5. 如果开了「高级数据保护」，临时关闭：设置 → [你的名字] → iCloud → 高级数据保护。有用户反馈这是收不到码的原因，装完可以再打开。
6. 关掉代理再试，或换手机热点。Apple 对代理 IP 比较敏感，可能直接不发码。不要连续重试，等 15–30 分钟。
7. 有付费开发者账号就用 API Key 模式，最省事。

#### 想换回小号 / 移除虚拟 Mac

```bash
xtool auth logout --reset-2fa
xtool auth status
```

然后到 <https://account.apple.com/> → Devices（或 iPhone 设置 → 你的名字 → 设备），找到那台虚拟 MacBook Pro，选择「从账户中移除」。确认不是你自己的真实设备再删。

把小号加到 iPhone 上，确保能收 2FA，再：

```bash
xtool auth login
```

选 `1`，输入小号的 Apple ID、密码和验证码。`xtool auth status` 确认账号已切换。SDK 不用重装。

### 7. 安装 Darwin SDK

登录成功后，`xtool setup` 会要求 Xcode.xip 路径。如果这一步中断了，认证信息已经保存，可以直接单独安装：

```bash
xtool sdk install /mnt/d/Downloads/Xcode_27.1.xip
```

把路径换成你实际找到的 Xcode.xip。安装会解压并构建 iOS Swift SDK，可能要十几分钟到几十分钟，期间不要中断，并确保磁盘空间充足。

验证：

```bash
swift sdk list
xtool sdk status
```

`swift sdk list` 里出现 `darwin` 就成功了。

### 8. 连接 iPhone（推荐：Apple Devices 中继）

这是目前验证可用的方式，比 usbipd 直通稳定。原理是：iPhone 留在 Windows，WSL 通过 27015 端口访问 Windows 上的 Apple 设备服务。

#### Windows 侧

1. 从 Microsoft Store 安装 **Apple Devices**（或 iTunes）。
2. 用 USB 连接 iPhone，解锁并点「信任」。
3. 打开 Apple Devices，确认能看到这台 iPhone。
4. 可选：确认服务在监听：

```powershell
netstat -ano | findstr 27015
```

应看到 `127.0.0.1:27015` 处于 `LISTENING`。

#### WSL 侧

先确认 WSL 是镜像网络模式。编辑 Windows 用户目录下的 `.wslconfig`：

```powershell
notepad $env:USERPROFILE\.wslconfig
```

加入（已有 `[wsl2]` 就只加下面两行）：

```ini
[wsl2]
networkingMode=mirrored
autoProxy=true
```

保存后重启 WSL：

```powershell
wsl --shutdown
```

等几秒再进入 Ubuntu，测试端口：

```bash
timeout 2 bash -c 'cat < /dev/null > /dev/tcp/127.0.0.1/27015' && echo open || echo closed
```

显示 `open` 后设置中继地址：

```bash
export USBMUXD_SOCKET_ADDRESS="127.0.0.1:27015"
ideviceinfo
```

`ideviceinfo` 能打印设备名称、序列号就说明通了。写进 `~/.bashrc` 持久化：

```bash
echo 'export USBMUXD_SOCKET_ADDRESS="127.0.0.1:27015"' >> ~/.bashrc
source ~/.bashrc
```

注意：用中继方案时，**不要**再 `usbipd attach`。iPhone 要留在 Windows 这边。`usbmuxd` 显示 `inactive`、`lsusb` 里没有 Apple 设备，都是正常的。

#### 如果 WSL 不是镜像模式（NAT）

在 WSL 里查 Windows 主机地址：

```bash
HOST_IP=$(ip route show default | awk '{print $3}')
echo $HOST_IP
```

管理员 PowerShell 做防火墙和端口转发（把 `<HOST_IP>` 换成上面的地址）：

```powershell
New-NetFirewallRule -DisplayName "WSL usbmux" -Direction Inbound -InterfaceAlias "vEthernet (WSL (Hyper-V firewall))" -Action Allow
netsh interface portproxy set v4tov4 listenport=27015 listenaddress=<HOST_IP> connectport=27015 connectaddress=127.0.0.1
```

WSL 里：

```bash
export USBMUXD_SOCKET_ADDRESS="<HOST_IP>:27015"
ideviceinfo
```

#### 备选：usbipd 直通

如果你更想直接把 USB 设备挂进 WSL：

```powershell
# 管理员 PowerShell
usbipd list
usbipd bind --busid <BUSID>
# 普通 PowerShell，保持 WSL 窗口开着
usbipd attach --wsl --busid <BUSID>
```

然后在 WSL 里 `idevicepair pair`，手机上点「信任」。这个方案已知会在 `xtool dev` 的 `[Connecting]` 阶段卡住（xtool issue #19），遇到就改用上面的 Apple Devices 中继。

### 9. 创建并运行第一个 App

```bash
cd ~
xtool new Hello
cd Hello
xtool dev
```

首次构建会编译 iOS SDK 模块，需要几分钟；后续会快很多。xtool 会自动注册设备、生成证书和描述文件、签名、安装。

手机上如果提示「不受信任的开发者」，去 设置 → 通用 → VPN 与设备管理 → 你的 Apple ID → 信任。如果提示需要开发者模式，去 设置 → 隐私与安全性 → 开发者模式 打开并重启。

### 10. 配置编辑器（可选）

Windows 上安装 VS Code，再安装 Swift 扩展（`swiftlang.swift-vscode`）。在 Ubuntu 项目目录里：

```bash
cd ~/Hello
code .
```

VS Code 提示在 WSL 里安装扩展时点安装。项目里的 `.bsp/xtool.json` 会让 SourceKit-LSP 通过 xtool 获取构建信息，补全和跳转都能用。

---

## 三、常见问题

### WSL 提示「检测到 localhost 代理配置，但未镜像到 WSL」

按第 8 节在 `.wslconfig` 里开启 `networkingMode=mirrored` 和 `autoProxy=true`，然后 `wsl --shutdown`。镜像模式下 WSL 和 Windows 共享 localhost，`127.0.0.1:7890` 这类代理地址就能用了。

如果不想改网络模式，也可以在 WSL 里手动指向 Windows 主机 IP，并让代理软件开启「允许局域网连接」：

```bash
export HOST_IP=$(ip route show default | awk '{print $3}')
export http_proxy="http://$HOST_IP:7890"
export https_proxy="http://$HOST_IP:7890"
```

`sudo` 不继承这些变量，apt 需要单独配置 `/etc/apt/apt.conf.d/99proxy`。如果 WSL 直连速度够用，这条警告可以忽略。

### apt 提示 Ignoring file 'ubuntu.sources.bak...'

备份文件放在了 `sources.list.d` 里，apt 会忽略它，不影响使用。移走即可：

```bash
sudo mkdir -p /root/apt-backups
sudo mv /etc/apt/sources.list.d/ubuntu.sources.bak.* /root/apt-backups/
```

### xtool 报 Could not read file or directory at path '...Xcode.xip'

路径不对或文件没下完。用第 4 节的 `ls` / `find` 命令确认真实路径，然后：

```bash
xtool sdk install <实际路径>
```

### swift 报 libncurses.so.6

```bash
sudo apt install -y libncurses6
```

### swift build 报 crtbeginS.o / cannot find -lgcc / libc not found

```bash
sudo apt install -y build-essential
```

### xtool dev 报 Executable "zip" is not found

```bash
sudo apt install -y zip
```

### xtool dev 卡在 Connecting

这是 WSL USB 直通的已知问题。改用第 8 节的 Apple Devices 中继方案。如果已经卡住，Ctrl+C；不生效就开新终端：

```bash
pkill -f xtool
```

### iPhone 显示「不受信任的开发者」

设置 → 通用 → VPN 与设备管理 → 你的 Apple ID → 信任。

### 免费 Apple ID 的签名 7 天过期

到期重新 `xtool dev` 安装即可。长期开发建议加入付费开发者计划（99 美元/年）。

### 设备列表里多出一台虚拟 Mac

这是密码登录模式模拟出来的设备。换号或清理：

```bash
xtool auth logout --reset-2fa
```

然后到 account.apple.com → Devices 移除那台 MacBook Pro。具体步骤见第 6 节。

### 磁盘空间

Xcode.xip 十几 GB，解压和构建 SDK 还会占更多空间。WSL 的 vhdx 只增不减，`D:\WSL` 可能涨到几十 GB。空间紧张时可以在 SDK 安装完成后删除 xip 文件。

---

## 四、附录：连接自检脚本

保存为 `~/check-usbmux.sh`，连接不上时运行：

```bash
cat > ~/check-usbmux.sh <<'EOF'
#!/usr/bin/env bash
set -u

GW=$(ip route show default 2>/dev/null | awk '{print $3}')
HOSTS=("127.0.0.1")
[ -n "${GW:-}" ] && HOSTS+=("$GW")

echo "=== 网络 ==="
echo "WSL IP: $(hostname -I 2>/dev/null)"
echo "默认网关(Windows 主机): ${GW:-未知}"
echo "USBMUXD_SOCKET_ADDRESS=${USBMUXD_SOCKET_ADDRESS:-<未设置>}"
echo

echo "=== 27015 端口 ==="
OPEN=""
for h in "${HOSTS[@]}"; do
  if timeout 2 bash -c "cat < /dev/null > /dev/tcp/$h/27015" 2>/dev/null; then
    echo "$h:27015 可连接"
    [ -z "$OPEN" ] && OPEN="$h"
  else
    echo "$h:27015 不可连接"
  fi
done
echo

echo "=== usbmuxd ==="
systemctl is-active usbmuxd 2>/dev/null || true
echo

echo "=== USB ==="
if command -v lsusb >/dev/null 2>&1; then
  lsusb | grep -i apple || echo "USB 上没有 Apple 设备（中继模式正常）"
else
  echo "lsusb 未安装（sudo apt install usbutils）"
fi
echo

echo "=== ideviceinfo ==="
if command -v ideviceinfo >/dev/null 2>&1; then
  echo "--- 默认（不设置环境变量） ---"
  timeout 5 ideviceinfo 2>&1 | head -4
  echo
  for h in "${HOSTS[@]}"; do
    echo "--- $h:27015 ---"
    USBMUXD_SOCKET_ADDRESS="$h:27015" timeout 5 ideviceinfo 2>&1 | head -4
    echo
  done
else
  echo "ideviceinfo 未安装"
fi

echo "=== 建议 ==="
if [ -n "$OPEN" ]; then
  echo "export USBMUXD_SOCKET_ADDRESS=\"$OPEN:27015\""
  echo "ideviceinfo"
else
  echo "两个地址都不通。先在 Windows 上确认 Apple 服务："
  echo "  netstat -ano | findstr 27015"
  echo "如果没有 LISTENING，打开 Apple Devices/iTunes 并连接 iPhone。"
  echo "如果 WSL 是 NAT 模式，还要做 portproxy 和防火墙规则。"
fi
EOF
chmod +x ~/check-usbmux.sh
~/check-usbmux.sh
```

---

## 五、命令速查

```bash
# 日常开发
cd ~/Hello
xtool dev

# 一键（使用上面的 iosdev.sh）
iosdev
iosdev ~/其他项目

# 连接检查
ideviceinfo | head
~/check-usbmux.sh

# 账号
xtool auth status
xtool auth logout --reset-2fa
xtool auth login

# SDK
swift sdk list
xtool sdk status

# 重新安装 xtool
cd ~
curl -fL "https://github.com/xtool-org/xtool/releases/latest/download/xtool-$(uname -m).AppImage" -o xtool
chmod +x xtool
sudo mv xtool /usr/local/bin/
```

---

## 检查清单

- [ ] `wsl -l -v` 显示 Ubuntu-24.04，VERSION 为 2
- [ ] `D:\WSL\Ubuntu\ext4.vhdx` 存在
- [ ] `swift --version` 显示 6.4.x，且没有 libc 警告
- [ ] `xtool --help` 正常
- [ ] `xtool auth status` 显示小号的 Apple ID 和 Team ID
- [ ] `swift sdk list` 显示 darwin
- [ ] Windows 上 Apple Devices 能看到 iPhone
- [ ] `127.0.0.1:27015` 可连接
- [ ] `ideviceinfo` 能读到设备
- [ ] 项目里有 `AGENTS.md`（以及 `CLAUDE.md` 软链接）
- [ ] `iosconnect` 能只检查设备连接（不安装）
- [ ] `iosdev` 能在项目目录里正常构建安装
- [ ] `xtool dev` 成功装到手机
