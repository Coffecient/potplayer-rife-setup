# SPDX-FileCopyrightText: 2026 Coffecient
# SPDX-License-Identifier: GPL-3.0-only
# See NOTICE.md for upstream references.

import builtins
import json
import os
from pathlib import Path
from typing import Any

import vapoursynth as vs
import vsmlrt

# RIFE_CONFIG_BEGIN
CONFIG = json.loads(r'''
{
  "model": "v4_25_lite",
  "multiplier": 2,
  "max_height": 1620,
  "scene_threshold": 0,
  "implementation": 2,
  "ensemble": false,
  "backend": "TRT",
  "device_id": 0,
  "num_streams": 2,
  "fp16": true,
  "use_cuda_graph": true,
  "static_shape": true,
  "min_shapes": [
    1280,
    720
  ],
  "opt_shapes": [
    1920,
    1080
  ],
  "max_shapes": [
    3840,
    2160
  ],
  "workspace": 0,
  "builder_optimization_level": null,
  "max_aux_streams": null,
  "max_tactics": null,
  "use_cudnn": null,
  "use_edge_mask_convolutions": null,
  "verbose": null,
  "trt_tf32": null,
  "trt_use_cublas": null,
  "trt_use_jit_convolutions": null,
  "trt_heuristic": null,
  "tiling_optimization_level": null,
  "l2_limit_for_tiling": null,
  "custom_args": null
}
''')
# RIFE_CONFIG_END


core = vs.core


def _mark_scene_changes(clip: vs.VideoNode, threshold: float) -> vs.VideoNode:
  if threshold <= 0 or clip.num_frames < 2:
    return clip

  luma = core.std.ShufflePlanes(clip, planes=0, colorfamily=vs.GRAY)
  following = luma[1:] + luma[-1]
  stats = core.std.PlaneStats(luma, following)

  def selector(n: int, f: list[vs.VideoFrame]) -> vs.VideoFrame:
    frame = f[0].copy()
    frame.props["_SceneChangeNext"] = int(
      n + 1 < clip.num_frames
      and f[1].props["PlaneStatsDiff"] > threshold
    )
    return frame

  return core.std.ModifyFrame(clip, clips=[clip, stats], selector=selector)


def _shape(name: str) -> tuple[int, int] | None:
  value = CONFIG[name]
  return tuple(value) if value is not None else None


def _build_backend() -> vsmlrt.backendT:
  local_appdata = os.environ.get("LOCALAPPDATA")
  if not local_appdata:
    raise vs.Error("LOCALAPPDATA is not available")

  engine_folder = Path(local_appdata) / "vsmlrt" / "engines"
  engine_folder.mkdir(parents=True, exist_ok=True)

  common: dict[str, Any] = dict(
    device_id=CONFIG["device_id"],
    num_streams=CONFIG["num_streams"],
    fp16=CONFIG["fp16"],
    use_cuda_graph=CONFIG["use_cuda_graph"],
    workspace=CONFIG["workspace"] or None,
    static_shape=CONFIG["static_shape"],
    engine_folder=str(engine_folder),
  )

  if not CONFIG["static_shape"]:
    common.update(
      min_shapes=_shape("min_shapes") or (0, 0),
      opt_shapes=_shape("opt_shapes"),
      max_shapes=_shape("max_shapes"),
    )

  optional = (
    "builder_optimization_level",
    "max_aux_streams",
    "max_tactics",
    "use_cudnn",
    "use_edge_mask_convolutions",
    "verbose",
    "tiling_optimization_level",
    "l2_limit_for_tiling",
    "custom_args",
  )
  common.update((name, CONFIG[name]) for name in optional if CONFIG[name] is not None)

  if CONFIG["backend"] == "TRT_RTX":
    return vsmlrt.BackendV2.TRT_RTX(**common)

  elif CONFIG["backend"] == "TRT":
    trt_options: dict[str, Any] = {"output_format": int(CONFIG["fp16"])}
    trt_optional = {
        "tf32": "trt_tf32",
        "use_cublas": "trt_use_cublas",
        "use_jit_convolutions": "trt_use_jit_convolutions",
        "heuristic": "trt_heuristic",
    }
    trt_options.update(
        (option, CONFIG[name])
        for option, name in trt_optional.items()
        if CONFIG[name] is not None
    )
    return vsmlrt.BackendV2.TRT(**common, **trt_options)

  else:
    raise vs.Error(f"Unsupported RIFE backend: {CONFIG['backend']}")


def rife(clip: vs.VideoNode) -> vs.VideoNode:
  if clip.format is None:
    raise vs.Error("RIFE requires a constant-format clip")

  max_height = CONFIG["max_height"]
  if max_height > 0 and clip.height > max_height:
    width = round(clip.width * max_height / clip.height / 2) * 2
    clip = core.resize.Bicubic(clip, width=width, height=max_height)

  source_format = clip.format.id
  matrix = clip.get_frame(0).props.get("_Matrix", 1)
  if matrix not in (1, 5, 6, 9, 10):
    matrix = 1

  clip = _mark_scene_changes(clip, CONFIG["scene_threshold"])
  rgb_format = vs.RGBH if CONFIG["fp16"] else vs.RGBS
  clip = core.resize.Bilinear(clip, format=rgb_format, matrix_in=matrix)
  clip = vsmlrt.RIFE(
    clip,
    multi=CONFIG["multiplier"],
    model=getattr(vsmlrt.RIFEModel, CONFIG["model"]),
    backend=_build_backend(),
    ensemble=CONFIG["ensemble"],
    video_player=True,
    _implementation=CONFIG["implementation"],
  )
  return core.resize.Bilinear(clip, format=source_format, matrix=matrix)


def _probe_output(clip: vs.VideoNode) -> vs.VideoNode:
  max_height = CONFIG["max_height"]
  if max_height > 0 and clip.height > max_height:
    width = round(clip.width * max_height / clip.height / 2) * 2
    clip = core.resize.Bicubic(clip, width=width, height=max_height)

  return core.std.AssumeFPS(
    clip,
    fpsnum=clip.fps_num * CONFIG["multiplier"],
    fpsden=clip.fps_den,
  )


def _is_main_pass() -> bool:
  return bool(globals().get("VpsFilterSourcePath"))


def _aux_warmup_done() -> bool:
  return bool(getattr(builtins, "_rife_trt_aux_warmup_done", False))


def _set_aux_warmup_done(value: bool) -> None:
  builtins._rife_trt_aux_warmup_done = value



clip = VpsFilterSource  # type: ignore[name-defined]
if _is_main_pass():
  _set_aux_warmup_done(False)
  clip = rife(clip)
elif not _aux_warmup_done():
  clip = rife(clip)
  _set_aux_warmup_done(True)
else:
  clip = _probe_output(clip)
clip.set_output()
