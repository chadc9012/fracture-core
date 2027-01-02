#!/usr/bin/env python3
"""World Fracture's trailer (owner, Jan 1: "Trailer for game"): cut from real in-game footage.

  1. capture: every clip in tools/trailer_shots.json filmed by tests/tools/_trailer_shot.tscn (Godot --fixed-fps 30,
     a numbered PNG a frame) into <work>/clips/<name>/
  2. cut:     the clips and the title cards (Rajdhani, the store art's face) in order, a short dip between shots,
              the game's own score underneath (two cues cross-faded: the tension one, then a boss cue) and the
              cinematic hits (audio/cinema) on the cards; a 1280x720, 30 fps H.264 MP4

  python3 tools/make_trailer.py capture --work /tmp/trailer [--only name,name] [--godot path]
  python3 tools/make_trailer.py cut --work /tmp/trailer --font Rajdhani-700.ttf --out trailer.mp4

The score cues are Claude's placeholders (audio/score/placeholder, tools/make_score.py); drop the owner's own track in
with --music to replace them.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent
W, H, FPS = 1280, 720, 30


def capture(args):
    shots = json.loads((GAME / "tools" / "trailer_shots.json").read_text())
    only = set(args.only.split(",")) if args.only else None
    for shot in shots["sequence"]:
        if "card" in shot or shot.get("clip") or (only and shot["name"] not in only):
            continue   # a card, or a reuse of another clip at another offset
        out = Path(args.work) / "clips" / shot["name"]
        if out.exists() and any(out.iterdir()) and not only:
            print("have", shot["name"])
            continue
        shutil.rmtree(out, ignore_errors=True)
        env = dict(os.environ, OUT=str(out), SECS=str(shot["secs"] + 0.5))
        for k, v in shot.get("env", {}).items():
            env[k] = str(v)
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", args.godot, "--fixed-fps", str(FPS),
               "--resolution", f"{W}x{H}", "--rendering-driver", "opengl3", "--path", str(GAME),
               "res://tests/tools/_trailer_shot.tscn"]
        print("capture", shot["name"], flush=True)
        try:
            r = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=2400)
            tail = r.stdout[-1500:] + r.stderr[-1500:]
        except subprocess.TimeoutExpired:
            tail = "timed out (the frames so far are kept)"
        n = len(list(out.glob("*.png"))) if out.exists() else 0
        print("  frames", n, "" if n else tail, flush=True)


def card_frame(text, sub, font, path, bg=None):
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
    img = Image.new("RGB", (W, H), (6, 3, 14))
    if bg:
        b = Image.open(bg).convert("RGB")
        s = max(W / b.width, H / b.height)
        b = b.resize((int(b.width * s) + 1, int(b.height * s) + 1))
        img.paste(b, ((W - b.width) // 2, (H - b.height) // 2))
    d = ImageDraw.Draw(img, "RGBA")
    size = 96 if len(text) < 18 else 72
    f = ImageFont.truetype(font, size)
    fs = ImageFont.truetype(font.replace("700", "500"), 34) if Path(font.replace("700", "500")).exists() else ImageFont.truetype(font, 34)
    if not text:
        img.save(path)
        return                               # a black beat
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    y = H // 2 - (24 if sub else 0)
    gd.text((W // 2, y), text, font=f, fill=(170, 90, 255, 200), anchor="mm")
    glow = glow.filter(ImageFilter.GaussianBlur(14))
    img.paste(glow, (0, 0), glow)
    d.text((W // 2, y), text, font=f, fill=(246, 238, 255), anchor="mm", stroke_width=2, stroke_fill=(20, 8, 40))
    if sub:
        d.text((W // 2, y + size * 0.78), sub, font=fs, fill=(214, 196, 255), anchor="mm")
    img.save(path)


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(r.stderr[-3000:])


def cut(args):
    shots = json.loads((GAME / "tools" / "trailer_shots.json").read_text())
    work = Path(args.work)
    parts = work / "parts"
    shutil.rmtree(parts, ignore_errors=True)
    parts.mkdir(parents=True)
    hits = []          # (seconds into the trailer, sfx path, gain dB)
    t = 0.0
    listing = []
    for i, shot in enumerate(shots["sequence"]):
        secs = float(shot["secs"])
        part = parts / f"{i:02d}.mp4"
        fade = min(0.35, secs / 4)
        if "card" in shot:
            png = parts / f"{i:02d}.png"
            bg = str(GAME.parent / shot["bg"]) if shot.get("bg") else None
            card_frame(shot["card"], shot.get("sub", ""), args.font, png, bg)
            # the card pushes in slowly as it fades in and out
            vf = (f"scale={W * 2}:{H * 2},zoompan=z='1+0.04*on/{int(secs * FPS)}':x='iw/2-(iw/zoom/2)':"
                  f"y='ih/2-(ih/zoom/2)':d={int(secs * FPS)}:s={W}x{H}:fps={FPS},"
                  f"fade=in:st=0:d={fade},fade=out:st={secs - fade}:d={fade}")
            run(["ffmpeg", "-y", "-loop", "1", "-i", str(png), "-t", str(secs), "-vf", vf, "-r", str(FPS),
                 "-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", str(part)])
            if shot.get("hit"):
                hits.append((t, str(GAME / shot["hit"]), float(shot.get("hit_db", -4))))
        else:
            src = work / "clips" / shot.get("clip", shot["name"])
            frames = sorted(src.glob("*.png"))
            if not frames:
                print("missing clip", shot["name"], "- skipped")
                continue
            skip = int(float(shot.get("skip", 0.5)) * FPS)
            vf = f"scale={W}:{H},fade=in:st=0:d={fade},fade=out:st={secs - fade}:d={fade}"
            if shot.get("grade"):
                vf = shot["grade"] + "," + vf
            run(["ffmpeg", "-y", "-framerate", str(FPS), "-start_number", str(skip), "-i", str(src / "%04d.png"),
                 "-t", str(secs), "-vf", vf, "-r", str(FPS), "-c:v", "libx264", "-preset", "veryfast", "-crf", "18",
                 "-pix_fmt", "yuv420p", str(part)])
            if shot.get("hit"):
                hits.append((t, str(GAME / shot["hit"]), float(shot.get("hit_db", -6))))
        listing.append(f"file '{part}'")
        t += secs
    (parts / "list.txt").write_text("\n".join(listing) + "\n")
    video = parts / "video.mp4"
    run(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", str(parts / "list.txt"), "-c", "copy", str(video)])
    total = t
    # the score: the owner's track, or two of the game's cues cross-faded at the turn; the hits on top
    music = shots["music"]
    ins = []
    if not args.music and music.get("score"):
        sys.exit("this shot list's music is a score: render it (tools/make_trailer_score.py) and pass --music")
    if args.music:
        # a finished cue cut to the trailer (tools/make_trailer_score.py, or the owner's own track)
        ins = ["-i", args.music]
        mix = f"[1:a]atrim=0:{total},afade=in:d=0.2,afade=out:st={total - 1.2}:d=1.2[m0]"
        n_in = 2
    else:
        a, b = GAME / music["intro"], GAME / music["action"]
        turn = float(music["turn"])
        ins = ["-i", str(a), "-stream_loop", "-1", "-i", str(b)]   # the action cue loops to the end
        mix = (f"[1:a]atrim=0:{turn + 2},afade=in:d=1.5,volume={music.get('intro_gain', 1.0)}[a];"
               f"[2:a]atrim={music.get('action_from', 0)}:{music.get('action_from', 0) + total - turn + 2},asetpts=PTS-STARTPTS,"
               f"volume={music.get('action_gain', 1.0)}[b0];"
               f"[a][b0]acrossfade=d=2:c1=tri:c2=tri,atrim=0:{total},afade=out:st={total - 3}:d=3[m0]")
        n_in = 3
    # NOVA (tools/make_trailer_voice.py): each line at its `at`, the music ducked under her
    vo = [] if not args.vo else [(float(l["at"]), str(Path(args.vo) / ("%02d.wav" % i))) for i, l in enumerate(shots.get("vo", []))]
    vo = [x for x in vo if Path(x[1]).exists()]
    for k, (at, path, db) in enumerate(hits):
        ins += ["-i", path]
        idx = n_in + k
        mix += f";[{idx}:a]volume={db}dB,adelay={int(at * 1000)}|{int(at * 1000)}[h{k}]"
    n_in += len(hits)
    if vo:
        vl = []
        for k, (at, path) in enumerate(vo):
            ins += ["-i", path]
            mix += f";[{n_in + k}:a]aformat=channel_layouts=stereo,adelay={int(at * 1000)}|{int(at * 1000)},volume=1.6[v{k}]"
            vl.append(f"[v{k}]")
        mix += f";{''.join(vl)}amix=inputs={len(vl)}:normalize=0,apad=whole_dur={total}[vo];[vo]asplit=2[vo1][vo2]"
        mix += ";[m0][vo1]sidechaincompress=threshold=0.03:ratio=6:attack=20:release=400[m]"
        labels = ["[m]", "[vo2]"]
    else:
        mix += ";[m0]anull[m]"
        labels = ["[m]"]
    labels += [f"[h{k}]" for k in range(len(hits))]
    mix += f";{''.join(labels)}amix=inputs={len(labels)}:normalize=0,alimiter=limit=0.9,aresample=48000[out]"
    # the finish (--cinematic): a film grade (a touch of contrast, teal shadows, warm highlights), a vignette and
    # 2.39:1 letterbox bars, as trailers are finished; otherwise the video goes through untouched
    vcodec = ["-c:v", "copy"]
    vmap = "0:v"
    if args.cinematic:
        bar = int((H - W / 2.39) / 2)
        mix += (f";[0:v]eq=contrast=1.08:saturation=1.1:gamma=0.97,colorbalance=rs=-0.03:bs=0.04:rh=0.04:bh=-0.03,"
                f"vignette=PI/5,drawbox=x=0:y=0:w={W}:h={bar}:color=black:t=fill,drawbox=x=0:y={H - bar}:w={W}:h={bar}:color=black:t=fill[vid]")
        vmap = "[vid]"
        vcodec = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p"]
    run(["ffmpeg", "-y", "-i", str(video)] + ins + ["-filter_complex", mix, "-map", vmap, "-map", "[out]"] + vcodec +
        ["-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", args.out])
    print("wrote", args.out, f"{total:.1f} s")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("step", choices=["capture", "cut"])
    p.add_argument("--work", default="/tmp/trailer")
    p.add_argument("--only", default="")
    p.add_argument("--godot", default=os.environ.get("GODOT", "/root/godot/Godot_v4.6.2-stable_linux.x86_64"))
    p.add_argument("--font", default="Rajdhani-700.ttf")
    p.add_argument("--music", default="")
    p.add_argument("--vo", default="", help="NOVA's lines (tools/make_trailer_voice.py --out)")
    p.add_argument("--cinematic", action="store_true", help="film grade, vignette and 2.39:1 letterbox")
    p.add_argument("--out", default="trailer.mp4")
    args = p.parse_args()
    capture(args) if args.step == "capture" else cut(args)


if __name__ == "__main__":
    main()
