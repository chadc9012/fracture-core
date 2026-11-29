"""Unattended Lumen renders of the Nexus street on the owner's Mac (owner Nov 29: "start rendering in unreal engine").

Started by tools/mac-render.command:
    UnrealEditor WorldFracture.uproject -ExecutePythonScript=<this file>
It makes a blank level, builds each street style from tools/street_render.py, frames two cameras per style, lets Lumen
and the auto exposure settle for a few seconds of frames, writes a HighResShot of each, then closes the editor.
The stills land in Saved/Screenshots (the .command copies them to ~/WorldFracture/shots/unreal).
"""
import os
import time

import unreal

HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE, "street_render.py")).read())  # wf_street, wf_camera, wf_shot, _log

W, H = int(os.environ.get("WF_SHOT_W", "2560")), int(os.environ.get("WF_SHOT_H", "1440"))
SETTLE = float(os.environ.get("WF_SETTLE_S", "12"))  # seconds of frames before each shot (Lumen + eye adaptation)

# (style, night) -> cameras (location, look-at) in Unreal metres
CAMS = [
    ((30.0, 11.4, 1.7), (-40.0, 5.0, 4.0)),    # pedestrian on the sidewalk, down the block
    ((-60.0, -2.0, 14.0), (20.0, 4.0, 3.0)),   # raised, over the road the other way
]
SHOTS = [("nexus", False), ("nexus", True), ("neon", True), ("coast", False)]

_plan = []
for style, night in SHOTS:
    _plan.append(("build", style, night))
    for i, cam in enumerate(CAMS):
        _plan.append(("cam", cam))
        _plan.append(("wait", SETTLE))
        _plan.append(("shot", "WF_%s_%s_%d" % (style, "night" if night else "day", i + 1)))
        _plan.append(("wait", 3.0))
_plan.append(("quit",))

_state = {"i": 0, "until": 0.0, "handle": None}


def _setup():
    # keep rendering at full rate while the editor window is behind other windows
    perf = unreal.get_default_object(unreal.EditorPerformanceSettings)
    perf.set_editor_property("throttle_cpu_when_not_foreground", False)
    levels.new_level("/Game/WF/Render/StreetRender")
    unreal.EditorLevelLibrary.editor_set_game_view(True)
    for cmd in ("r.ScreenPercentage 100", "r.Lumen.Reflections.Allow 1", "r.VolumetricFog 1", "ShowFlag.Grid 0"):
        unreal.SystemLibrary.execute_console_command(None, cmd)


def _tick(dt):
    now = time.time()
    if now < _state["until"]:
        return
    if _state["i"] >= len(_plan):
        return
    step = _plan[_state["i"]]
    _state["i"] += 1
    try:
        if step[0] == "build":
            wf_street(step[1], night=step[2])
        elif step[0] == "cam":
            wf_camera(step[1][0], step[1][1])
        elif step[0] == "wait":
            _state["until"] = now + step[1]
        elif step[0] == "shot":
            wf_shot(step[1], W, H)
        elif step[0] == "quit":
            _log("renders done")
            unreal.unregister_slate_post_tick_callback(_state["handle"])
            unreal.SystemLibrary.quit_editor()
    except Exception as e:  # one bad scene should not stop the rest
        _log("step failed", step, e)


_setup()
_state["handle"] = unreal.register_slate_post_tick_callback(_tick)
_log("render plan:", len(_plan), "steps,", W, "x", H)
