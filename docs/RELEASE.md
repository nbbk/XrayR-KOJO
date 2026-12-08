# 从源码发布 XrayR-KOJO

## 自动发布

从 v0.9.5 起，`VERSION` 指定的是本仓库版本。上游 XrayR 固定在 v0.9.4，提交为 `944e8cd6a8376d6daa86e9e445b8afb8264c0b33`。兼容补丁及测试放在 `patches/`，上游 MPL-2.0 许可证保留在源码和二进制包内。

1. 新建 `docs/releases/vX.Y.Z.md`，同时将 `VERSION` 更新为对应的新标签。
2. 推送到 main 时，工作流先核对上游提交、应用补丁，并使用本地 HTTP 模拟面板执行测试。
3. 全部 18 个目标编译成功后，工作流验证 ZIP 并生成 `SHA256SUMS.txt`。先上传草稿，再发布为 Latest。失败时检查 Actions 日志和现有草稿，不要重新使用已公开的标签。
4. 发布后下载对应安装包，用 `sha256sum --ignore-missing -c SHA256SUMS.txt` 核验。Linux 用户可用 `xrayr update` 更新。

## 本地构建

在干净的 Linux 检出目录运行以下命令。需要 Bash、Git、Go 1.25、zip、unzip、file 和支持竞态检测的编译工具链。

```bash
bash tools/prepare-core.sh
(cd core && go test -mod=readonly -race ./api/sspanel -run '^TestKOJO' -count=1 -v)
bash tools/build-core.sh linux-64
bash tools/build-core.sh linux-arm64-v8a
```

源码归档位于仓库根目录，安装包输出至 `dist/`。工作流使用同一份打过补丁的源码构建各架构。源码归档包含上游配套的 geoip.dat 和 geosite.dat，未额外更新规则库。生产环境如有自定义数据文件，请先备份。

## 历史手动发布流程

本仓库的安装脚本只从 `nbbk/XrayR-KOJO` 自己的 GitHub Releases 下载二进制，不再依赖已经停止维护的上游仓库。

## v0.9.4 首次发布

在仓库根目录运行通用发布工具：

```powershell
.\tools\release.ps1 v0.9.4
```

脚本会扫描 `C:\Users\Administrator\Desktop\XrayR v0.9.4` 中的 ZIP 文件，创建或更新 GitHub Release，生成 `SHA256SUMS.txt` 并上传全部资产。该 PowerShell 文件使用 UTF-8 BOM 保存，可以在 Windows PowerShell 5.1 中正常显示中文。

建议在发布目录中同时保留源码归档，便于长期备份并满足开源许可证的源码可获得性要求：

```text
XrayR-0.9.4.tar.gz
XrayR-0.9.4.zip
```

至少上传最常用 Linux 二进制：

```text
XrayR-linux-64.zip
XrayR-linux-arm64-v8a.zip
XrayR-linux-arm32-v7a.zip
```

如果希望保留完整多架构支持，可上传：

```text
XrayR-linux-32.zip
XrayR-linux-64.zip
XrayR-linux-arm32-v5.zip
XrayR-linux-arm32-v6.zip
XrayR-linux-arm32-v7a.zip
XrayR-linux-arm64-v8a.zip
XrayR-linux-mips32.zip
XrayR-linux-mips32le.zip
XrayR-linux-mips64.zip
XrayR-linux-mips64le.zip
XrayR-linux-ppc64le.zip
XrayR-linux-riscv64.zip
XrayR-linux-s390x.zip
```

用户本地当前文件目录：

```text
C:\Users\Administrator\Desktop\XrayR v0.9.4
```

该目录中的 Windows、macOS、FreeBSD 等 ZIP 包也会一并上传保存，但 Linux 一键安装脚本只会自动选择 `XrayR-linux-*.zip`。

## 发布后验证

普通 AMD64 / x86_64 VPS：

```bash
bash <(curl -Ls https://raw.githubusercontent.com/nbbk/XrayR-KOJO/main/install.sh)
```

Oracle ARM / ARM64 VPS：安装器会自动选择：

```text
XrayR-linux-arm64-v8a.zip
```

安装完成后检查：

```bash
xrayr version
xrayr status
xrayr log
```

首次安装若面板参数尚未配置：

```bash
xrayr config
xrayr restart
```

## 手工上传已有安装包

保持资产命名规则不变，例如：

```text
v0.9.5
└── XrayR-linux-64.zip
└── XrayR-linux-arm64-v8a.zip
...
```

将文件放入 `C:\Users\Administrator\Desktop\XrayR v0.9.5`，然后执行：

```powershell
.\tools\release.ps1 v0.9.5
```

服务器执行：

```bash
xrayr update
```

会自动查找最新 Release。指定版本可执行：

```bash
xrayr update v0.9.4
```

## 重要原则

- 不覆盖 `/etc/XrayR/config.yml`。
- 更新前自动备份程序与配置。
- 新版本启动失败时自动回滚。
- 不要再次把本仓库设置成上游 Fork 的自动同步目标。
- Release 二进制应对应可获得的源代码快照，并保留原项目许可证与版权信息。
