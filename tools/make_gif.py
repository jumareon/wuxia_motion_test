"""찍어 둔 장면(png/jpg)을 GIF 하나로 잇는다.

사용: python make_gif.py <장면 폴더> <출력.gif> [장 간격 ms=67] [색 수=96]
- 도트 그림은 디더링 없이 색을 줄여야 점이 번지지 않는다.
- 도트 그림을 줄이면(NEAREST 라도) 점 크기가 들쭉날쭉해지므로 크기는 그대로 둔다.
"""
import glob
import os
import sys

from PIL import Image


def main() -> None:
    src, out = sys.argv[1], sys.argv[2]
    ms = int(sys.argv[3]) if len(sys.argv) > 3 else 67
    colors = int(sys.argv[4]) if len(sys.argv) > 4 else 96
    files = sorted(glob.glob(os.path.join(src, "*.png")) + glob.glob(os.path.join(src, "*.jpg")))
    if not files:
        sys.exit("장면 파일이 없습니다: " + src)
    frames = [Image.open(f).convert("RGB").quantize(colors, dither=Image.Dither.NONE) for f in files]
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=ms, loop=0)
    print(out, len(frames), "장", os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
