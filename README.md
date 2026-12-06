# RIFE frame interpolation for PotPlayer

English | [简体中文](./README.zh-CN.md)

Play a 24 fps video at 48 fps in PotPlayer using RIFE v4.25 Lite, VapourSynth, and TensorRT. The installer sets up a portable runtime for your Windows account. You don't need a system-wide Python installation, the CUDA Toolkit, 7-Zip, or administrator access to run the setup script.

## Before you start

- Use **Windows 10 or 11 x64**, [64-bit PotPlayer](https://potplayer.daum.net/), and an NVIDIA GPU supported by TensorRT 10.16. Allow **at least 6 GB** on the installation drive (about 2.74 GB of downloads), plus space for compiled engines.
- **Keep the bundled VapourSynth R79.** The TensorRT plugin in vs-mlrt v15.16 still uses API 3. R79 warns that the API is deprecated but can run the plugin; [R80 removed API 3](https://github.com/vapoursynth/vapoursynth/blob/R80/src/core/vscore.cpp#L2327-L2335). Don't upgrade VapourSynth on its own.
- **Check the driver, not the Toolkit.** [vs-mlrt v15.16](https://github.com/AmusementClub/vs-mlrt/releases/tag/v15.16) ships a CUDA 13.2 runtime. The CUDA version in `nvidia-smi` need not read exactly 13.2. [NVIDIA lists R580 or newer](https://docs.nvidia.com/deploy/cuda-compatibility/minor-version-compatibility.html) for CUDA 13.x minor-version compatibility. If you meet that threshold, try your current driver first; some engines may still require a newer one. For older drivers, [update the NVIDIA driver](https://www.nvidia.com/Download/index.aspx).

Already use another VapourSynth environment? Setup won't silently replace its user registration. If it reports a conflict, keep your existing registration unless you intend to switch.

## 1. Install

1. **Unblock the ZIP before extracting it.** Right-click the downloaded ZIP → **Properties → General**. If **Unblock** appears, select it and click **Apply → OK**. Extract the whole ZIP. If you already extracted it and Windows blocked the launcher, unblock the ZIP and extract it again into a fresh folder.
2. Double-click [Install-RIFE.cmd](./Install-RIFE.cmd) in the extracted folder. Run it as your **normal user**. Setup downloads and verifies the packages, checks the TensorRT plugin, and registers the portable environment for your account without changing the system PATH. It installs into **`%LOCALAPPDATA%\PotPlayer-RIFE`**, not into the folder you extracted. Keep the window's three paths handy: the filter, the test script, and the playback script.

<details>
<summary>Choose another drive or download mirror</summary>

Open a terminal in the extracted folder. For example:

```powershell
.\Install-RIFE.cmd -InstallDir "D:\PotPlayer-RIFE"
```

`-InstallDir` is the **final installation folder**, not its parent. This example creates `D:\PotPlayer-RIFE\runtime` and `D:\PotPlayer-RIFE\scripts` directly. Choose a new or empty folder, not the root of a drive or a folder containing other files.

Downloads use the official sources by default. To use a pip mirror, append `-PipIndexUrl "https://pypi.tuna.tsinghua.edu.cn/simple"`. For GitHub downloads, append `-GitHubProxy "https://gh-proxy.com/"`. These options work separately or together. The pip mirror is only used for the pip wheel; a GitHub proxy must accept a prefix followed by the full HTTPS URL. If a download stops, rerun the same command.

</details>

## 2. Connect the filter in PotPlayer

1. Fully exit PotPlayer, then reopen it. Press **F5** and open **Filter Control → Video Decoder → Built-in Video Codec/DXVA Settings**. Enable hardware acceleration and set **DXVA2 Copy-Back** to **D3D11: Auto**.
2. Open **Global Filter Priority** (or your profile's filter priority list). Follow the numbers in the screenshot: **①** Click **Add external filter** and open the `vapoursynth_filter_64.ax` path printed by setup. **②** Click the **VapourSynth Filter name** so the whole row turns blue; ticking the checkbox does not select the row. **③** Open **Filter information**. Set the filter to **Prefer** (shown as **强制使用** in the screenshot); you can do this before or after picking the script. Ignore the unrelated Bluesky filter.

   ![PotPlayer: add an external filter, click its name to highlight the row, then open Filter information. The dashed box marks the priority setting.](./docs/images/potplayer-external-filter-steps.png)

3. Under **Script to use**, **①** click **Browse** and choose `test.vpy` from the path printed by setup, **②** check the path, and **③** click **OK**. Play a video. **External VapourSynth Filter OK** should appear at the top left. If it doesn't, check that the filter is active before troubleshooting the model: this test doesn't use RIFE.

   ![SynthFilter: browse for a VPY file, check its path, and confirm. The screenshot shows the final playback script rather than the test script.](./docs/images/synthfilter-script-selection-steps.png)

4. Go back to **Browse**, switch to `RIFE_TRT.vpy`, and reopen the video. The first playback builds an engine and can take longer to start. Press **Tab** with a 24 fps clip: the **output** should be about 48 fps even though the source still reads 24 fps.

## Disable or uninstall

**To turn interpolation off temporarily**, untick **VapourSynth Filter** in PotPlayer's filter list and reopen the video.

**To uninstall**, first back up your playback script if you edited it. Remove the filter from PotPlayer's list, fully exit PotPlayer, then double-click [Uninstall-RIFE.cmd](./Uninstall-RIFE.cmd) **in the installation folder**. Check the folder shown and confirm. You don't need to edit environment variables manually.

If a build cache exists, the uninstaller then shows its full path (normally `%LOCALAPPDATA%\vsmlrt\engines`). **If you're unsure, press Enter to keep it.** Enter or `n` keeps the cache; only `y` deletes the entire cache directory. Other vs-mlrt scripts may share these engines and need to rebuild them next time.

## License

Original project code is licensed under [GPL-3.0-only](./LICENSE). See [NOTICE.md](./NOTICE.md) for the license scope, documentation and screenshots, and third-party credits.
