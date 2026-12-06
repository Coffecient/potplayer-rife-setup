# 在 PotPlayer 里用 RIFE 插帧

[English](./README.md) | 简体中文

适用于 **Windows 10/11 x64、64 位 PotPlayer、支持此版 TensorRT 的 NVIDIA 显卡**。默认用 RIFE v4.25 Lite 做 2 倍插帧，例如 24 → 48 fps。不用全局安装 Python、CUDA Toolkit 或 7-Zip。

> **VapourSynth 请用 R79，不要单独升级。** 本方案实测组合是 **VapourSynth R79 + vs-mlrt v15.16（TensorRT）**。后者的 `vstrt.dll` 仍用 API 3，而 [VapourSynth 从 R80 起已移除 API 3](https://github.com/vapoursynth/vapoursynth/blob/R80/src/core/vscore.cpp#L2327-L2335)。R79 上出现 `API3 … deprecated` 是警告，仍能插帧；在 R80–R82 上则无法加载这个插件。安装脚本已锁定 R79，无需手动选版。

**旧驱动能用吗？** [vs-mlrt v15.16 发布说明](https://github.com/AmusementClub/vs-mlrt/releases/tag/v15.16)表示运行包已升级到 CUDA 13.2，并不是要求 `nvidia-smi` 的 CUDA Version 必须显示 13.2。[NVIDIA 的小版本兼容表](https://docs.nvidia.com/deploy/cuda-compatibility/minor-version-compatibility.html)给出的 CUDA 13.x 驱动门槛是 **R580 系列或更新**。达到门槛可先用现有驱动试播，但不保证所有 TensorRT 引擎都能在旧驱动上编译。低于 R580 请更新驱动，单装 Toolkit 不能替代。

| 谁来做                   | 具体工作                                                                                                                                                                                    |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 用户 / 系统安装程序      | 准备 [64 位 PotPlayer](https://potplayer.daum.net/)；按上面的兼容说明判断是否需要更新 [NVIDIA 驱动](https://www.nvidia.com/Download/index.aspx)。                                             |
| 脚本（普通用户权限即可） | 下载并核验便携 Python、VapourSynth、SynthFilter、TensorRT 运行包和模型；部署播放脚本、自检插件，最后设置**当前用户**的 `VSSCRIPT_PATH`。不改系统级 PATH，不运行滤镜的系统注册程序。 |
| 用户 / PotPlayer         | 选择 Copy-Back、挂接外部滤镜、用自己的视频确认效果。脚本不改播放器配置。                                                                                                                    |

## 1. 双击安装

已经装过其他 VapourSynth？本工具不会自动替换已有的用户注册；若提示冲突，先保留原环境。第一次安装的用户无需处理。

1. **先解除锁定，再解压。** 右键下载的项目 ZIP → **属性 → 常规** → 在底部勾选 **解除锁定** → **应用 / 确定**，然后解压整个 ZIP。没有此选项表示文件未带该下载标记，可直接解压。若已解压且启动被拦，先解除 ZIP 的锁定，再重新解压到新目录。
2. 在解压后的文件夹里双击 [Install-RIFE.cmd](./Install-RIFE.cmd)，不用管理员权限。脚本会另外创建 **`%LOCALAPPDATA%\PotPlayer-RIFE`** 作为安装目录，不会装在 ZIP 的解压目录里。下载约 2.74 GB，安装盘建议预留 **至少 6 GB**，另留引擎缓存空间。完成后，窗口会列出滤镜和两个 VPY 的完整路径，下一步直接照着选。

<details>
<summary>想换安装盘，或下载太慢？</summary>

在解压后的文件夹里打开终端。例如，要装到 D 盘：

```powershell
.\Install-RIFE.cmd -InstallDir "D:\PotPlayer-RIFE"
```

`-InstallDir` 填的是**最终安装目录，不是它的上一级**。上例会直接创建 `D:\PotPlayer-RIFE\runtime`、`D:\PotPlayer-RIFE\scripts` 等，不会再套一层 `PotPlayer-RIFE`。选一个不存在的新目录或空文件夹，不要填盘根目录或放了其他文件的文件夹。

默认从官方直连下载。需要加速时，可在同一条命令后加 `-PipIndexUrl "https://pypi.tuna.tsinghua.edu.cn/simple"` 或 `-GitHubProxy "https://gh-proxy.com/"`，也可同时使用。pip 镜像只用于 pip wheel；GitHub 代理须支持“前缀/完整 HTTPS URL”。中断后重跑同一命令即可。

</details>

## 2. 在 PotPlayer 挂接一次

1. **彻底退出播放器，重新打开**。按 F5 → 滤镜 → 内置解码器/DXVA 设置，启用硬件加速，将 **DXVA2 Copy-Back** 设为 **D3D11: 自动选择**。
2. 打开**滤镜 → 全局滤镜优先权**（或个人滤镜）。① 点 **添加外部滤镜**，打开安装窗口列出的 **vapoursynth_filter_64.ax**；② **点 VapourSynth Filter 的名称，让整行变蓝**，不是在左边的小方框打勾；③ 点 **滤镜信息**。该滤镜的优先顺序设为 **强制使用** 即可，先设或等选完脚本再设都可以。无需理会图中的 Bluesky 滤镜。

   ![① 添加外部滤镜；② 点击滤镜名称而非复选框；③ 打开滤镜信息。虚线框是强制使用选项。](./docs/images/potplayer-external-filter-steps.png)

3. 在 **Script to use** 一栏，① 点 **Browse**，先选安装目录中的 **test.vpy** 做测试；② 核对路径；③ 点 **确定**。播放视频，左上角应显示 **External VapourSynth Filter OK**，表示滤镜已正确加载。看不到字时先检查滤镜是否在播放链中。这一步还不涉及模型，所以不必重装模型。

   ![滤镜设置：浏览、核对 VPY 路径、确定；图中展示切换到正式插帧脚本后的状态](./docs/images/synthfilter-script-selection-steps.png)
4. 字幕测试通过后，在同一处改选 **RIFE_TRT.vpy**（如上图，以自己的实际路径为准），重新打开视频。首次播放会自动编译引擎；用 24 fps 的片段按 Tab 查看**输出**是否约 48 fps（源帧率仍为 24）。看到测试字样只说明滤镜连通，不代表已经插帧。

## 停用或卸载

**只想暂时关闭插帧？** 在 PotPlayer 的滤镜列表里取消勾选 **VapourSynth Filter**，重新打开视频即可。

**要卸载？** 如果自己改过播放脚本，先另存一份。在滤镜列表选中该滤镜，点 **移除**，彻底退出 PotPlayer，再双击**安装目录里**的 [Uninstall-RIFE.cmd](./Uninstall-RIFE.cmd)，核对目录后确认。无需手改环境变量。

卸载完成后，如果有构建缓存，窗口会显示它的完整路径（通常是 `%LOCALAPPDATA%\vsmlrt\engines`）。**不确定就按回车**：回车或输入 `n` 都会保留缓存；只有输入 `y` 才删除整个缓存目录。它可能也被其他 vs-mlrt 脚本使用，删除后下次播放可能需要重新编译引擎。

## 许可证

项目自有代码按 [GPL-3.0-only](./LICENSE) 授权。文档和截图的使用范围、第三方来源与许可见 [NOTICE.md](./NOTICE.md)。
