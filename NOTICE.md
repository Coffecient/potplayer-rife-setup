# 来源与使用说明

这是独立的 PotPlayer 配置工具，不是 PotPlayer、NVIDIA 或下列项目的官方发行版。发布项目源码不等于获得了打包播放器、DLL 或权重的许可。

## 许可范围 / License scope

**项目自有代码。** Copyright © 2026 Coffecient。标有 `SPDX-License-Identifier: GPL-3.0-only` 的项目自有代码（安装和卸载脚本、VPY 脚本及 HTML 配置页）按 [GNU GPL 第 3 版](./LICENSE)授权。可按 GPL 条款使用、修改和再分发，无需另行取得许可。

**文档与截图。** 双语快速指南、本文和截图不纳入 GPL 授权。欢迎分享项目链接；除法律另有规定或已有许可外，转载、改编发布自有文档或标注请先取得权利人许可。手写搭建长文和参数手册不随项目分发。截图中的界面及商标归各自权利人，序号仅用于说明操作。

**English.** Original project code marked `GPL-3.0-only` is licensed under [GNU GPL version 3](./LICENSE). The bilingual guides, this notice, and the screenshots are not covered by that license. Sharing links is welcome; no additional permission to republish or adapt the project’s own documentation or annotations is granted. Third-party software, models, interfaces, and trademarks remain subject to their respective terms.

## 第三方来源 / Third-party credits

| 本方案使用的内容 | 来源与边界 |
| --- | --- |
| 便携解释器、安装工具 | [CPython 3.13.12](https://www.python.org/downloads/release/python-31312/)、[pip 25.3](https://pypi.org/project/pip/25.3/)、[7-Zip 26.06](https://github.com/ip7z/7zip/releases/tag/26.06)。解压工具也由用户运行时下载。 |
| 视频框架及滤镜 | [VapourSynth R79](https://github.com/vapoursynth/vapoursynth/releases/tag/R79)、[SynthFilter v1.4.10](https://github.com/CrendKing/avisynth_filter/releases/tag/v1.4.10)。锁定 R79 是因为本版 vstrt 插件使用 API 3，而 VapourSynth 从 R80 起已移除该接口。保留原包中的版权、许可证和说明。 |
| 推理后端 | [vs-mlrt v15.16](https://github.com/AmusementClub/vs-mlrt/releases/tag/v15.16) 包含不同来源的组件；项目代码的许可不取代 [NVIDIA TensorRT 条款](https://docs.nvidia.com/deeplearning/tensorrt/latest/reference/sla.html)或 CUDA 等随包条款。 |
| 模型 | [vs-mlrt External Models](https://github.com/AmusementClub/vs-mlrt/releases/tag/external-models) 提供本方案使用的 ONNX 转换包；原模型见 [Practical-RIFE](https://github.com/hzwer/Practical-RIFE#trained-model)。代码、原权重与转换包应分别核对，不能靠“免费下载”推定可重新授权。 |
| 播放器与脚本思路 | [PotPlayer](https://potplayer.daum.net/) 由用户从官网取得。VPY 的播放器适配、分辨率缩放思路参考了 [mpv-lazy](https://github.com/hooke007/MPV_lazy) 和 [K7sfunc](https://github.com/LumeCraft-Labs/K7sfunc)。K7sfunc 的 [`src/` 许可](https://github.com/LumeCraft-Labs/K7sfunc/blob/e38de55edd01dee8d232f4133aeec1120dd915fa/src/LICENSE)注明 Copyright © 2025 hooke007，采用 GPL-3.0-or-later。 |

**给发布者。** 发布脚本、配置页和说明即可，不上传安装目录、下载缓存、引擎或第三方整合包；切勿删除上游署名。若要发布改编的第三方代码，应核对具体来源版本、保留所需声明并履行其许可；授权不明确的片段先替换或取得许可。为自己的发布保留带作者署名的源文件、版本记录和带日期的原始发布链接，便于读者核对来源，也便于发生冒名转载时举证。下载哈希只验证文件一致性，不证明权属。
