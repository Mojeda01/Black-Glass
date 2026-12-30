import subprocess
import sys
from pathlib import Path

WIDTH = 640
HEIGHT = 360
RATE = "100/3"
FRAMES = 60
DURATION = FRAMES * 0.03
OUT = Path(__file__).with_name("buffering.gif")

HALF_WIDTH = 0.36
HALF_HEIGHT = 0.17
CORNER = 0.025
PERIMETER = 4 * (HALF_WIDTH + HALF_HEIGHT)


def channel(tail_gain, tail_falloff, head_gain):
    return ";".join([
        "st(0,(X-W/2)/H)",
        "st(1,(Y-H/2)/H+0.06)",
        f"st(2,abs(ld(0))-{HALF_WIDTH - CORNER})",
        f"st(3,abs(ld(1))-{HALF_HEIGHT - CORNER})",
        f"st(4,hypot(max(ld(2),0),max(ld(3),0))+min(max(ld(2),ld(3)),0)-{CORNER})",
        f"st(5,clip(ld(0),-{HALF_WIDTH},{HALF_WIDTH})+{HALF_WIDTH})",
        f"st(6,clip(ld(1),-{HALF_HEIGHT},{HALF_HEIGHT})+{HALF_HEIGHT})",
        f"st(7,if(gt(ld(2),ld(3)),"
        f"if(gt(ld(0),0),{2 * HALF_WIDTH}+ld(6),{PERIMETER}-ld(6)),"
        f"if(lt(ld(1),0),ld(5),{4 * HALF_WIDTH + 2 * HALF_HEIGHT}-ld(5)))/{PERIMETER})",
        f"st(7,mod(N/{FRAMES}-ld(7)+2,1))",
        "st(8,exp(-pow((1-ld(7))/0.006,2)))",
        f"st(8,{tail_gain}*(exp(-ld(7)*{tail_falloff})+ld(8))+{head_gain}*(exp(-ld(7)*60)+ld(8)))",
        "st(9,exp(-pow(ld(4)/0.0035,2)))",
        "st(6,clip(-ld(4)/0.006,0,1))",
        "st(5,exp(-abs(ld(4))/0.022))",
        "clip(ld(6)*(9+7*clip(0.5-ld(1)/0.34,0,1))+ld(9)*26+ld(8)*(ld(9)*200+ld(5)*34),0,255)",
    ])


def build():
    graph = (
        f"color=c=black:s={WIDTH}x{HEIGHT}:r={RATE}:d={DURATION + 0.1:.3f},format=gbrp,"
        f"geq=r='{channel(0.85, 7, 0.45)}':g='{channel(0.09, 9, 1.0)}':b='{channel(0.10, 9, 1.0)}',"
        "split[a][b];"
        "[a]palettegen=max_colors=200:stats_mode=full:reserve_transparent=0[p];"
        "[b][p]paletteuse=dither=bayer:bayer_scale=4"
    )
    return ["ffmpeg", "-y", "-hide_banner", "-loglevel", "warning",
            "-filter_complex", graph, "-frames:v", str(FRAMES),
            "-gifflags", "-offsetting-transdiff", "-loop", "0", str(OUT)]


if __name__ == "__main__":
    sys.exit(subprocess.run(build()).returncode)
