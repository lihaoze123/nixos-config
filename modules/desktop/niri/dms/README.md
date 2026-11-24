# DMS on Niri

DMS 是唯一的桌面外壳，所有开启 `my.desktop.enable` 的主机都使用它
（`modules/desktop/niri/home.nix` 据此设置 `programs.dank-material-shell.enable`）。

Home Manager 通过官方 DMS v1.6.2 模块管理 `dms.service`，运行包使用
仓库锁定的 `pkgs.dux-shell` 和 `pkgs.quickshell`。DMS 随 Niri 图形会话启动，
负责状态栏、通知、壁纸、启动器、剪贴板和锁屏。
`modules/desktop/default.nix` 通过 `services.displayManager.dux-greeter` 与
`programs.dux-search` 提供 greeter、文件搜索，并启用 UPower、电源模式与 AccountsService；
laptop 的指纹驱动及 PAM 开关在 `hosts/laptop/hardware.nix`，目前均已关闭。

`niri/config.kdl` 来自本目录的 `niri.kdl`，它包含 `base.kdl`。所有主机共用
`modules/desktop/niri/config.kdl`（有仓库检出时为可编辑链接，`my.configPath = null` 时为 store 副本）；
主机差异只有 `outputs.kdl`（由 `my.desktop.outputs` 生成）及各可选特性模块按需生成的片段（如 `computer-use.kdl`、`wallpaper-engine.kdl`、`speech-bindings.kdl`）。

## 配置归属

| 配置 | 管理方式 |
| --- | --- |
| `~/.config/niri/config.kdl` | Home Manager 部署本目录的 `niri.kdl`，负责加载下列文件 |
| `~/.config/niri/base.kdl` | 链接到仓库的 `modules/desktop/niri/config.kdl`，保留原有窗口管理配置 |
| `~/.config/niri/scratchpad.kdl`、`scratchpad.py` | Home Manager 部署通用 IPC scratchpad 的工作区、快捷键和会话脚本 |
| `~/.config/niri/outputs.kdl` | Home Manager 由主机的 `my.desktop.outputs` 生成，greeter 使用同一份输出 |
| `~/.config/niri/computer-use.kdl` | 由 `modules/desktop/codex-computer-use.nix` 在启用 `my.desktop.codexComputerUse` 时部署，为 agent 驱动的窗口加边框 |
| `~/.config/niri/wallpaper-engine.kdl` | 由 `modules/desktop/wallpaper-engine.nix` 在启用 `my.desktop.wallpaperEngine` 时部署 |
| `~/.config/niri/speech-bindings.kdl` | 由 `modules/desktop/fcitx5/hotwords.nix` 在启用 `my.desktop.input.speech` 时部署语音加热词快捷键 |
| `~/.config/niri/dms-bindings.kdl` | Home Manager 部署本目录的静态 `binds.kdl` |
| `~/.config/niri/dms/*.kdl` | DMS 界面生成，放在基础配置之后加载，让界面调整生效 |
| `~/.config/DankMaterialShell/settings.json` | DMS 界面设置，可写且重建时保留 |
| `~/.local/state/DankMaterialShell/session.json` | 壁纸、明暗模式等本机状态，可写且重建时保留 |

`default.nix` 中的 `initialSettings`、`initialSession` 只在文件不存在时初始化。
已有设置不会被覆盖。首次安装默认使用紫色主题、24 小时制和仓库壁纸；
外部主题模板默认关闭，可以之后在 DMS 中启用。

启用 DMS 时，Home Manager 安装并配置 `Papirus-Dark` 图标主题，供 Qt
查找输入法、蓝牙等托盘图标。DMS 的图标主题保持「System Default」即可。
修改后重建并重启 `dms.service`，让 Qt 重新加载图标主题。

配套安装 `adw-gtk3`、`qt5ct`、`qt6ct` 和 `khal`。Qt 平台主题在用户会话、
systemd 用户服务和 Niri 中分别配置，Qt5 使用 `qt5ct`，Qt6 使用 `qt6ct`。
Qt 工具的配置保持可写，供 DMS 管理。需要应用动态配色时，在 DMS 的
Theme & Colors 设置中启用主题模板及 Apply GTK/Qt Themes；已保存的设置
不会在重建时被覆盖。若托盘图标没有继承系统主题，可在 Qt 工具中选择
`Papirus-Dark`。

日历事件支持已启用；显示个人日程前，需要配置 `khal` 的日历来源。
共享桌面模块通过 nixpkgs 原生 `programs.dux-search` 安装文件搜索，并让
`dsearch.service` 随图形会话启动。可用 `systemctl --user status dsearch`
检查服务，在 DMS 启动器中使用文件搜索。

**界面调整会保存在本机，但不会自动进入 Git。** 想让某项偏好在新机器上也
复现，可将对应值加入上述初始配置；修改初始值不会覆盖本机已有文件。
Niri 的固定默认值可写入仓库的 KDL，DMS 生成的片段拥有更后的覆盖顺序。
不要把 GUI 管理的 JSON 或 KDL 链接到只读 Nix store，否则界面无法正常保存。

## HHKB 快捷键

现有 Niri 的 `Mod` 是 `Alt`，不需要 Win 键。

| 按键 | 功能 |
| --- | --- |
| `Print` | Quick Capture 框选截图并编辑 |
| `Ctrl+Print` | Quick Capture 当前屏幕截图并编辑 |
| `Alt+Print` | Quick Capture 当前窗口截图并编辑 |
| `Ctrl+Alt+Space` 或 `Alt+P` | 应用启动器 |
| `Ctrl+Alt+N` | 通知中心 |
| `Ctrl+Alt+M` | 进程监视器 |
| `Ctrl+Alt+,` | DMS 设置 |
| `Alt+V` | 剪贴板历史 |
| `Alt+N` | 打开／关闭 DMS 便签 |
| `Alt+X` | 小鹤字根表（覆盖层，Esc 关闭） |
| `Alt+Shift+X` | 小鹤反查：打开启动器并填入 `;` |
| `Alt+Ctrl+X` | 小鹤加词：打开启动器并填入 `;+` |
| `Alt+Ctrl+T` | 语音加热词：打开启动器并填入 `热+` |
| `Alt+Shift+反引号` | 将任意当前窗口收进 scratchpad |
| `Alt+反引号` | 呼出最近收起的窗口；聚焦后再按则收起 |
| `Alt+Ctrl+反引号` | 循环呼出下一个 scratchpad 窗口 |

### 通用 scratchpad

所有桌面主机使用普通命名工作区 `scratch` 暂存窗口，不绑定应用，不启动新程序，
无需修改 patched Niri。先收起一个或多个窗口，再在任意显示器的工作区呼出。
呼出窗口会转为浮动并居中；窗口原来的应用、进程和内容保持运行。
多个窗口按最近收起优先排列，循环快捷键会收起当前聚焦的 scratchpad 后显示下一个。
如果呼出的窗口失去焦点，切换快捷键先重新聚焦它，再按一次才收起。

`scratch` 仍会出现在 Overview、工作区列表和上下切换中，并影响数字工作区索引。
误进暂存区时，先切回普通工作区再呼出；也可用原有窗口移动操作直接移出。
脚本按全局工作区 ID 跨屏移动窗口，收起时留在当前工作区；之前聚焦的窗口
仍在同一工作区时会恢复焦点。

要将当前呼出的窗口移出管理，执行：

```bash
python3 ~/.config/niri/scratchpad.py release
```

窗口保持当前位置及浮动状态，可用 `Alt+Shift+V` 切回平铺。
成员和顺序保存在 `$XDG_RUNTIME_DIR/niri-scratchpad-*.json`，按 Niri socket
区分会话，不依赖后台守护进程。丢失状态后会从暂存区恢复成员；退出 Niri 后不保留。

回归检查：`python3 modules/desktop/niri/tests/test-scratchpad.py`。

剪贴板历史由 DMS 自带的服务记录。
截图快捷键通过 IPC 调用已安装并启用的 `quickCapture` 插件，与状态栏部件
使用同一套截图和编辑功能，覆盖基础配置中的 Niri 原生截图快捷键；其中 `Alt+Print` 通过 `dms-window-capture` 调用 Niri 原生 `screenshot-window` 保留透明通道后再经 `openImage` IPC 传入编辑器，避免 `dms screenshot window` 丢失 Alpha 通道导致透明边缘变黑。
小鹤功能由独立仓库 [dms-xhup](https://github.com/lihaoze123/dms-xhup) 的 DMS 插件提供，在 fcitx5 模块中部署，
用法见 [反查](../../fcitx5/docs/xhup-lookup.md) 与 [加词](../../fcitx5/docs/add-user-word.md)。
语音热词使用本仓库的 [VoCoType 热词插件](../../fcitx5/dms-hotwords/README.md)，
直接维护原来的语音词库，支持 `热+NixOS = 尼克斯 | nix os` 添加热词及纠错别名。

## 扩展插件

各特性模块通过内部扩展点 `my.desktop.dms.plugins` 注册插件，`plugins.nix` 统一部署链接并调用 `initialize-plugins.py`。
首次接入时初始化启用状态与默认设置，之后保留 DMS 界面中的开关、参数和状态栏布局。

| 插件 | 入口与用法 |
| --- | --- |
| Calculator | `Alt+P` 打开启动器，输入 `= sqrt(144)`；回车复制结果 |
| Translate | 启动器输入 `>hello world`，默认译为中文；`>en 你好` 指定英文 |
| Dankscale | 状态栏与控制中心查看 Tailscale 设备、连接状态及出口节点 |
| Dank Pomodoro Timer | 状态栏启动番茄钟，默认工作 25 分钟、短休息 5 分钟 |
| Phone Connect | 状态栏查看手机、配对、传文件与响铃；后端使用 Valent |
| Linux Wallpaper Engine | 插件设置中选择动态壁纸，支持单屏、播放列表与跨屏 |

Linux Wallpaper Engine 是可选功能，各主机默认关闭。在目标主机的
`hosts/<主机>/default.nix` 中设置 `my.desktop.wallpaperEngine.enable = true;`
（需要 `my.desktop.enable = true;`），才会由 Home Manager 安装插件、
`linux-wallpaperengine` 引擎与 ImageMagick。首次初始化启用插件，之后保留
界面中的开关与设置；关闭 feature 会移除插件及其专用 Niri 配置，保留用户设置。
启用时，`wallpaper-engine.kdl` 的 `layer-rule` 将动态壁纸放入概览背景，
`layout.background-color` 设为 `transparent`，让普通桌面也能显示该背景；插件使用引擎与 ImageMagick
的 Nix store 路径，无需等待重新登录后更新 PATH。

需要手动在 Steam 中购买并安装 Wallpaper Engine，并订阅、下载创意工坊壁纸。
应用系统配置后执行 `systemctl --user restart dms.service`，在 DMS 设置的
Plugins → Linux Wallpaper Engine 中选择壁纸。默认 Steam 路径会自动发现；
其他安装位置在 Custom Paths 中指定 Assets Folder（Wallpaper Engine 的
`assets` 目录）和 Backgrounds Folder（包含各壁纸目录的父目录）。
可用 `dms ipc call linuxWallpaperEngine picker` 打开壁纸选择器。
若引擎已运行却仍显示静态壁纸，在 DMS 的显示器设置中关闭内置壁纸显示：
`settings.json` 的 `screenPreferences.wallpaper` 应为 `[]`，避免静态壁纸
与引擎争用背景层。修改后重启 `dms.service`。切回静态壁纸时先禁用插件，
再恢复壁纸显示器选择（所有显示器为 `["all"]`）；原壁纸路径仍会保留。
上游说明见 [插件仓库](https://github.com/sgtaziz/dms-wallpaperengine) 与
[引擎仓库](https://github.com/Almamu/linux-wallpaperengine)。

翻译依赖 translate-shell 在线服务，翻译文本会发往所选服务。
默认目标语言只在首次初始化时设置，可在插件设置中修改。
Dankscale 和番茄钟仅首次自动加入第一条启用的状态栏，之后可自由移动或移除。
首次添加状态栏组件时，会重启正在运行的 DMS 用户服务以刷新布局。
Tailscale 用户管理权限由 laptop 的 `services.tailscale.extraSetFlags`
配置为 `--operator=chumeng`。应用系统配置之前，也可通过 Dankscale 的
授权按钮完成本机认证。不要把插件配置文件链接到只读 Nix store。

Phone Connect 使用现有 GVfs 和 GCR SSH agent，在 Nautilus 中浏览手机文件。
Valent 用户服务随图形会话启动；laptop 的 `programs.kdeconnect` 安装 Valent
并开放协议所需的 TCP/UDP 1714–1764 端口；Avahi 服务广播支持局域网自动发现。
手机安装 KDE Connect，连接同一局域网后在 Phone Connect 中发起配对，
并在手机上确认。
Valent 服务显式加载 GVfs 模块；本地补丁通过 `wl-copy` / `wl-paste`
使用 Niri 的 data-control 协议，支持后台读写剪贴板。
同时关闭仅用于 GNOME/Mutter 的剪贴板适配器，避免它抢占 GTK 适配器。
手机到电脑的剪贴板接收需要在 Valent 的配对设备设置中开启自动接收
（`auto-pull`）；该设置按设备保存在本机，重建时保留。
Android 10 及以上通常需要在手机 KDE Connect 中点击“发送剪贴板”。
电脑到手机保留手动发送，不默认开启自动推送所有复制内容。
手机文件浏览还需要在 KDE Connect 中选择并授权共享目录。
首次部署需要应用系统配置使防火墙生效。

## 应用配置

在仓库根目录执行：

```bash
nixos-rebuild build --flake .#laptop
sudo nixos-rebuild switch --flake .#laptop
```

从临时试用首次切换后，保存工作并注销、重新登录，以结束临时服务并由
`dms.service` 接管。之后配置不再依赖试用脚本或 `~/.cache/dms-trial-*`。

可用 `systemctl --user status dms.service` 检查启动结果，
用 `journalctl --user -u dms.service -b` 查看日志。
