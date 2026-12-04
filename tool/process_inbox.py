"""art_inbox/ 의 그림을 처리해 assets/characters/ 로 옮깁니다. (GitHub Actions에서 실행)"""
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from prepare_characters import prepare  # noqa: E402

MBTI = "(?:[ei][ns][tf][jp])"
PATTERN = re.compile(rf"^(male|female)_{MBTI}(?:_m(?:0[1-9]|1[0-2])|_(?:great|good|calm|care))?$")
BG_PATTERN = re.compile(rf"^bg_(?:(male|female)_{MBTI}|(male|female)_(day|night)_(great|good|calm|care)_[1-9])$")
EXTS = {".png", ".jpg", ".jpeg", ".webp"}


def save_background(src, name):
    """배경 그림은 배경을 지우지 않고, 폭 1080px 이하 WebP로만 줄여요."""
    from PIL import Image
    im = Image.open(src).convert("RGB")
    if im.width > 1080:
        im = im.resize((1080, round(im.height * 1080 / im.width)), Image.LANCZOS)
    out = Path("assets/backgrounds")
    out.mkdir(parents=True, exist_ok=True)
    im.save(out / f"{name}.webp", "WEBP", quality=82, method=6)

inbox = Path("art_inbox")
check = inbox / "_check"
done, bad = [], []
for f in sorted(inbox.iterdir()):
    if not f.is_file() or f.suffix.lower() not in EXTS:
        continue
    name = f.stem.strip().lower().replace(" ", "_").replace("-", "_")
    if BG_PATTERN.match(name):
        try:
            save_background(f, name[3:])
            f.unlink()
            done.append(name)
        except Exception as e:
            check.mkdir(exist_ok=True)
            shutil.move(str(f), check / f.name)
            bad.append(f"{f.name} ({e})")
        continue
    if not PATTERN.match(name):
        check.mkdir(exist_ok=True)
        shutil.move(str(f), check / f.name)
        bad.append(f.name)
        continue
    try:
        prepare(f, name)
        f.unlink()
        done.append(name)
    except Exception as e:  # 처리 실패한 그림도 확인 폴더로
        check.mkdir(exist_ok=True)
        shutil.move(str(f), check / f.name)
        bad.append(f"{f.name} ({e})")

summary = [f"## 그림 처리 결과", f"- 앱에 넣은 그림: {len(done)}장"]
summary += [f"  - {n}" for n in done]
if bad:
    summary += [f"- 이름을 확인해야 하는 그림 {len(bad)}장 (art_inbox/_check 로 옮김)"]
    summary += [f"  - {n}" for n in bad]
text = "\n".join(summary)
print(text)
out = Path(__import__("os").environ.get("GITHUB_STEP_SUMMARY", "/dev/null"))
with out.open("a", encoding="utf-8") as fh:
    fh.write(text + "\n")
Path("art_inbox_result.txt").write_text(str(len(done)))
