# 来源与使用说明

这是独立的 PotPlayer 配置工具，不是 PotPlayer、NVIDIA 或下列项目的官方发行版。发布项目源码不等于获得了打包播放器、DLL 或权重的许可。

| 本方案使用的内容 | 来源与边界 |
| --- | --- |
| 便携解释器、安装工具 | [CPython 3.13.12](https://www.python.org/downloads/release/python-31312/)、[pip 25.3](https://pypi.org/project/pip/25.3/)、[7-Zip 26.06](https://github.com/ip7z/7zip/releases/tag/26.06)。解压工具也由用户运行时下载。 |
| 视频框架及滤镜 | [VapourSynth R79](https://github.com/vapoursynth/vapoursynth/releases/tag/R79)、[SynthFilter v1.4.10](https://github.com/CrendKing/avisynth_filter/releases/tag/v1.4.10)。锁定 R79 是因为本版 vstrt 插件使用 API 3，而 VapourSynth 从 R80 起已移除该接口。保留原包中的版权、许可证和说明。 |
| 推理后端 | [vs-mlrt v15.16](https://github.com/AmusementClub/vs-mlrt/releases/tag/v15.16) 包含不同来源的组件；项目代码的许可不取代 [NVIDIA TensorRT 条款](https://docs.nvidia.com/deeplearning/tensorrt/latest/reference/sla.html)或 CUDA 等随包条款。 |
| 模型 | [vs-mlrt External Models](https://github.com/AmusementClub/vs-mlrt/releases/tag/external-models) 提供本方案使用的 ONNX 转换包；原模型见 [Practical-RIFE](https://github.com/hzwer/Practical-RIFE#trained-model)。代码、原权重与转换包应分别核对，不能靠“免费下载”推定可重新授权。 |
| 播放器与脚本思路 | [PotPlayer](https://potplayer.daum.net/) 由用户从官网取得。VPY 的播放器适配、分辨率缩放思路参考了 mpv-lazy 和 [K7sfunc](https://github.com/LumeCraft-Labs/K7sfunc)，相关贡献不主张为本项目独创。 |

**使用与分享。** 本项目自有脚本和教程供读者下载、在自己的设备上运行和调整。欢迎分享原项目链接；公开可读不等于放弃著作权。除法律另有规定或已有许可外，转载全文、再发行或商用自有内容请先取得权利人许可。本说明只涉及权利人有权授权的部分，不改变上游许可，也不限制上游许可已授予的权利。

**手写长文与截图。** 精简安装包只附快速指南和两张标注图，不包含手写《搭建全记录》。读者可以自己复现安装方法；这与复制原文、冒名发表是两回事。截图中的软件界面及商标归相应权利人，序号仅用于说明操作。

**给发布者。** 发布脚本、配置页和说明即可，不上传安装目录、下载缓存、引擎或第三方整合包；切勿删除上游署名。若要发布改编的第三方代码，应核对具体来源版本、保留所需声明并履行其许可；授权不明确的片段先替换或取得许可。为自己的发布保留带作者署名的源文件、版本记录和带日期的原始发布链接，便于读者核对来源，也便于发生冒名转载时举证。下载哈希只验证文件一致性，不证明权属。
