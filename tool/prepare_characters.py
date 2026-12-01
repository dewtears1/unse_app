"""캐릭터 일러스트를 앱용 PNG로 정리합니다.

- 밝은 단색(흰색·아이보리) 배경을 투명하게 지웁니다. 가장자리와 이어진 배경만 지워서 옷의 흰 부분은 남아요.
- 캐릭터와 떨어져 있는 작은 장식(흩날리는 꽃잎, 반짝이)은 지웁니다. 앱이 애니메이션으로 따로 그려요.
- 여백을 잘라내고 높이 1200px 이하로 줄입니다.

사용법: python3 tool/prepare_characters.py 입력.png male_enfp
       → assets/characters/male_enfp.webp
       python3 tool/prepare_characters.py --batch 폴더
       → 폴더 안의 male_enfp_m01.png 같은 파일을 모두 처리
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage


def prepare(src: Path, name: str, out_dir: Path = Path("assets/characters"), tol: float = 34.0) -> Path:
    im = Image.open(src).convert("RGBA")
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    h, w, _ = rgb.shape

    # 배경색 추정: 테두리 픽셀의 중앙값
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    bg = np.median(border, axis=0)
    dist = np.linalg.norm(rgb - bg, axis=2)
    sat = rgb.max(axis=2) - rgb.min(axis=2)
    bg_like = (dist < tol) & (sat < 40)

    # 가장자리와 이어진 배경만 선택
    labels, _ = ndimage.label(bg_like)
    edge_ids = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    edge_ids = edge_ids[edge_ids != 0]
    background = np.isin(labels, edge_ids)
    # 팔과 몸 사이처럼 갇힌 배경 조각도 배경색과 거의 같고 충분히 크면 지움
    strict = (dist < 14) & (sat < 16)
    slabels, sn = ndimage.label(strict & ~background)
    if sn:
        ssizes = ndimage.sum(strict, slabels, range(1, sn + 1))
        big = [i + 1 for i, s in enumerate(ssizes) if s > h * w * 0.0015]
        background |= np.isin(slabels, big)

    # 캐릭터 본체만 남기기 (작게 떨어진 꽃잎·반짝이 제거)
    fg = ~background
    fg = ndimage.binary_opening(fg, iterations=1)
    flabels, n = ndimage.label(fg)
    if n == 0:
        raise SystemExit("캐릭터를 찾지 못했어요")
    sizes = ndimage.sum(fg, flabels, range(1, n + 1))
    keep_ids = [i + 1 for i, s in enumerate(sizes) if s >= sizes.max() * 0.04]
    fg = np.isin(flabels, keep_ids)

    # 가장자리를 부드럽게
    alpha = Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    out = im.copy()
    out.putalpha(alpha)

    ys, xs = np.where(fg)
    pad = int(max(h, w) * 0.02)
    box = (max(xs.min() - pad, 0), max(ys.min() - pad, 0), min(xs.max() + pad, w), min(ys.max() + pad, h))
    out = out.crop(box)
    if out.height > 1100:
        out = out.resize((round(out.width * 1100 / out.height), 1100), Image.LANCZOS)

    out_dir.mkdir(parents=True, exist_ok=True)
    # WebP로 저장해 용량을 1/5 정도로 줄임 (416장이어도 앱 용량이 감당할 수준)
    dest = out_dir / f"{name}.webp"
    out.save(dest, "WEBP", quality=82, method=6)
    return dest


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--batch":
        for f in sorted(Path(sys.argv[2]).iterdir()):
            if f.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp"):
                print(prepare(f, f.stem.lower()))
        sys.exit(0)
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    out_dir = Path(sys.argv[3]) if len(sys.argv) > 3 else Path("assets/characters")
    print(prepare(Path(sys.argv[1]), sys.argv[2], out_dir))
