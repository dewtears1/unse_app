"""배경 그림 64장 프롬프트 문서를 만듭니다: python3 tool/make_bg_prompts.py → docs/background_prompts.md"""
from pathlib import Path

COMMON = ("anime background art, detailed painterly Korean traditional fantasy scenery, no people, no characters, no text, "
          "vertical 4:5, eye-level camera, an open empty flat ground area in the lower center (bottom 15%) "
          "where a character will stand, soft depth of field in the far background")

PLACES = {
    "male": ["Joseon palace courtyard with dancheong-painted eaves and stone-paved yard",
             "hanok village alley with tiled roofs and stone walls",
             "wooden pavilion (jeongja) terrace beside a lotus pond",
             "bamboo grove path with a stone-paved clearing"],
    "female": ["heavenly palace terrace floating above the clouds with jade railings",
               "celestial garden with a moonlit pond and a stone bridge",
               "sacred mountain plateau with waterfalls and floating clouds",
               "starlit heavenly courtyard paved with white marble and cloud patterns"],
}
MOODS = {
    "great": ("아주 좋은 날", {"day": "festive and radiant, bright sunshine, blooming plum and peach blossoms, colorful silk banners and paper lanterns",
                              "night": "festive night, glowing lanterns everywhere, gentle fireworks in the sky, warm golden light"}),
    "good": ("좋은 날", {"day": "pleasant clear blue sky, warm sunlight, fresh green leaves, cheerful mood",
                        "night": "clear night with a bright full moon, soft lantern light, peaceful and happy mood"}),
    "calm": ("무난한 날", {"day": "serene and quiet, light morning mist, soft pastel colors, still water",
                          "night": "calm night, thin mist, soft moonlight, quiet stars, gentle blue tones"}),
    "care": ("위로가 필요한 날", {"day": "gentle soft rain, cozy and comforting, warm light from a paper window, wet stones reflecting light, not gloomy",
                                "night": "cozy rainy night, warm glowing lanterns under the eaves, comforting and safe atmosphere, not gloomy"}),
}

lines = ["# 배경 그림 프롬프트 (64장)", "",
         "남녀 × 낮밤 × 운세 분위기 4가지 × 4장이에요. 앱은 그날의 **성별·시간(낮 6~18시)·운세 분위기**에 맞는 4장 중 하나를 날짜에 따라 골라 보여줘요.", "",
         "**공통 규칙**",
         "- 사람·캐릭터·글자는 넣지 마세요. 캐릭터는 앱이 위에 세워요.",
         "- 아래쪽 가운데에 캐릭터가 설 **평평한 바닥**을 비워두세요.",
         "- 세로 4:5 비율이 가장 잘 맞아요.",
         "- 파일 이름 그대로 저장해서 `art_inbox`에 올려주세요.", ""]
for g, gl in (("male", "도령"), ("female", "선녀")):
    for t, tl in (("day", "낮"), ("night", "밤")):
        lines += [f"## {gl} · {tl}", ""]
        for m, (ml, desc) in MOODS.items():
            for i, place in enumerate(PLACES[g], 1):
                name = f"bg_{g}_{t}_{m}_{i}.png"
                lines += [f"**{ml} {i}** — 파일: `{name}`", "```",
                          f"{place}, {'daytime' if t == 'day' else 'nighttime'}, {desc[t]}, {COMMON}.", "```", ""]
Path("docs/background_prompts.md").write_text("\n".join(lines), encoding="utf-8")
print("ok")
