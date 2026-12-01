"""캐릭터 일러스트 프롬프트 문서를 만듭니다.

python3 tool/make_prompts.py
→ docs/character_prompts.md  (기본 32장)
→ docs/monthly_prompts_male.md, docs/monthly_prompts_female.md  (월별 16×12장씩)
"""
from pathlib import Path

# T(사고형) 8명은 "강하고 섹시한 카리스마", F(감정형) 8명은 "사랑스럽고 다정한" 분위기
STRONG = {"INTJ", "INTP", "ENTJ", "ENTP", "ISTJ", "ESTJ", "ISTP", "ESTP"}

MALE = [
    ("INTJ", "서휘", "책사 도령", "sharp calculating eyes, cool smirk", "neat side-parted black hair", "navy blue and gold", "a rolled strategy scroll"),
    ("INTP", "이안", "궁리 도령", "lazy half-lidded genius gaze, faint smirk", "tousled black hair", "slate blue-gray and jade", "a small glowing star orb"),
    ("ENTJ", "강율", "장군 도령", "commanding intense gaze, confident grin", "short swept-back black hair", "deep crimson and gold", "a closed folding fan held like a baton"),
    ("ENTP", "하랑", "재담꾼 도령", "mischievous wink, teasing grin", "messy brown hair", "orange and indigo", "a golden folding fan"),
    ("INFJ", "윤슬", "선비 도령", "gentle warm smile, kind eyes", "soft curtain-bangs black hair", "mint jade and white", "a calligraphy brush"),
    ("INFP", "은호", "시인 도령", "shy dreamy smile", "soft wavy black hair", "lilac and white", "a plum blossom branch"),
    ("ENFJ", "태오", "풍류 도령", "bright welcoming smile", "side-parted black hair", "teal green and coral", "a daegeum bamboo flute"),
    ("ENFP", "도윤", "한량 도령", "sunny big laugh", "fluffy messy brown hair", "sunflower yellow and indigo", "a red-and-blue cheongsachorong lantern"),
    ("ISTJ", "정헌", "규율 도령", "stoic piercing gaze, composed", "very neat black hair", "royal blue and silver", "a bound book"),
    ("ISFJ", "해온", "다정 도령", "soft caring smile", "soft curtain-bangs black hair", "sky blue and pink", "a pink norigae tassel charm"),
    ("ESTJ", "무진", "관아 도령", "firm authoritative gaze, slight smirk", "slicked neat black hair", "black and crimson with gold", "an official decree scroll"),
    ("ESFJ", "지후", "잔치 도령", "cheerful friendly smile", "side-parted black hair", "light pink and indigo", "a festival lantern"),
    ("ISTP", "류한", "장인 도령", "cool aloof half-smile, smoldering eyes", "messy black hair", "ochre and black with teal", "a bamboo flute twirled in one hand"),
    ("ISFP", "소운", "화공 도령", "quiet artistic smile", "soft curtain-bangs black hair", "lime green and lavender", "an ink painting brush"),
    ("ESTP", "범준", "무사 도령", "bold fierce grin, daring eyes", "wild side-swept black hair", "vermilion and black with silver", "a jade norigae on the belt, dynamic action pose"),
    ("ESFP", "라온", "광대 도령", "huge stage smile, dancing", "messy brown hair", "red with rainbow saekdong sleeves", "a golden fan for a fan dance"),
]

FEMALE = [
    ("INTJ", "월하", "달빛 선녀", "cool enigmatic gaze, subtle smirk", "long sleek straight black hair with gold ornament", "silver-white, deep navy and lavender", "a crescent moon charm"),
    ("INTP", "성하", "별빛 선녀", "aloof curious half-smile", "long braid with gold daenggi ribbon", "sky blue, indigo and mint", "a small glowing star"),
    ("ENTJ", "홍련", "봉황 선녀", "regal commanding gaze, confident smile", "high topknot with gold binyeo hairpin", "gold and crimson with phoenix motifs", "a red folding fan"),
    ("ENTP", "나래", "바람 선녀", "playful daring wink", "twin buns with ribbons", "mint and teal with yellow", "an open fan"),
    ("INFJ", "은하", "은하 선녀", "serene gentle smile", "long straight black hair", "lilac and purple with galaxy sparkles", "a small star"),
    ("INFP", "이슬", "이슬 선녀", "soft dreamy smile", "long braid with pink daenggi ribbon", "white, mint and light pink", "a flower"),
    ("ENFJ", "다솜", "햇살 선녀", "warm bright smile", "high bun with gold hairpin", "sunny yellow, coral and pink", "a red norigae"),
    ("ENFP", "아라", "꽃바람 선녀", "sparkling laugh", "twin buns with flowers", "light pink, fresh green and yellow", "a flower"),
    ("ISTJ", "정연", "학 선녀", "cool composed elegant gaze", "neat high bun with silver hairpin", "white with crane motifs, royal blue and silver", "a scroll"),
    ("ISFJ", "소담", "구름 선녀", "soft caring smile", "long braid", "sky blue, white cloud patterns and pink", "a peach"),
    ("ESTJ", "가온", "단청 선녀", "fierce confident gaze, red lips", "sleek high bun with gold hairpin", "teal and crimson with dancheong patterns", "a fan"),
    ("ESFJ", "도화", "복사꽃 선녀", "sweet welcoming smile", "high bun with flower pin", "light pink and peach with white", "a peach"),
    ("ISTP", "서리", "서리 선녀", "icy cool alluring gaze", "long sleek straight black hair", "silver, frosty blue-gray and icy blue", "a flute"),
    ("ISFP", "연우", "연꽃 선녀", "gentle artistic smile", "long braid", "pink, mint and lime with lotus motifs", "a lotus flower"),
    ("ESTP", "노을", "노을 선녀", "bold fiery grin, daring eyes", "twin buns", "sunset orange, purple and red", "a lantern"),
    ("ESFP", "채운", "채운 선녀", "radiant stage smile", "twin buns with ribbons", "white with rainbow saekdong sleeves and red", "a fan for a fan dance"),
]

STYLE = ("anime-style illustration, soft cel shading, detailed gold embroidery, high quality, "
         "full body, vertical 3:4, plain pure white background, no petals, no sparkles, "
         "no background objects, no text, adult character in their early twenties")

VIBE_STRONG_M = "strong and sexy charismatic vibe, tall athletic build, sleek fitted silhouette, confident powerful pose, smoldering gaze, tasteful and fully clothed"
VIBE_SOFT_M = "sweet and charming vibe, friendly warm pose"
VIBE_STRONG_F = "strong and sexy charismatic vibe, elegant tall figure, sleek fitted silhouette, confident powerful pose, alluring gaze, tasteful and fully clothed"
VIBE_SOFT_F = "lovely and sweet vibe, graceful gentle pose"

MONTHS = [
    (1, "1월 · 설날", "New Year Seollal outfit: festive seolbim hanbok with rainbow saekdong accents and a warm fur-trimmed vest"),
    (2, "2월 · 정월대보름", "Jeongwol Daeboreum outfit: deep night-blue hanbok with full-moon gold embroidery, holding a small paper lantern"),
    (3, "3월 · 매화", "early spring outfit: pastel hanbok embroidered with white and pink plum blossoms, light silk"),
    (4, "4월 · 벚꽃", "cherry blossom outfit: airy light-pink hanbok with sakura embroidery, gauzy sleeves"),
    (5, "5월 · 단오", "Dano festival outfit: fresh green dano-bim hanbok with iris (changpo) motifs, holding a round fan"),
    (6, "6월 · 수국", "early summer outfit: cool blue-violet hanbok with hydrangea embroidery, light ramie fabric"),
    (7, "7월 · 칠석", "Chilseok outfit: starry midnight-blue hanbok with milky way and magpie embroidery, translucent layers"),
    (8, "8월 · 한여름", "midsummer outfit: breezy white ramie (mosi) hanbok with lotus motifs, light summer fabric, holding a folding fan"),
    (9, "9월 · 추석", "Chuseok harvest outfit: rich silk hanbok in gold, burgundy and amber with full-moon and rice motifs"),
    (10, "10월 · 단풍", "autumn foliage outfit: hanbok in maple red and orange with falling maple leaf embroidery"),
    (11, "11월 · 늦가을", "late autumn outfit: layered hanbok with a long durumagi coat in ginkgo yellow and earthy brown"),
    (12, "12월 · 동지·겨울", "winter solstice outfit: snowy white and crimson winter hanbok with fur-trimmed coat, warm winter headwear accent"),
]

POSES_SOFT = [
    "front view, bright smile, waving",
    "three-quarter view to the left, playful wink",
    "three-quarter view to the right, laughing with eyes closed",
    "looking back over the shoulder, gentle smile",
    "head tilted, cute surprised expression",
    "slightly low angle, cheerful pose with arm raised",
    "side profile, soft dreamy smile looking up",
    "front view, shy smile, hands together",
    "three-quarter view, holding the item close, warm smile",
    "head tilted the other way, cheeky grin",
    "front view, calm content smile",
    "three-quarter view, joyful jump pose",
]

POSES_STRONG = [
    "front view, confident smirk, hand on hip",
    "three-quarter view to the left, intense gaze over the shoulder",
    "three-quarter view to the right, sly wink",
    "slightly low angle, powerful stance, chin up",
    "side profile, cool distant gaze",
    "looking back over the shoulder, alluring half-smile",
    "head tilted, teasing smile",
    "front view, arms crossed, charismatic look",
    "three-quarter view, brushing hair back, smoldering eyes",
    "dynamic pose, coat or sleeves flowing in the wind",
    "front view, rare genuine smile",
    "three-quarter view, holding the item, fierce confident grin",
]


def base_prompt(c, male):
    mbti, name, title, face, hair, colors, item = c
    strong = mbti in STRONG
    if male:
        who = "a handsome Korean K-pop idol man in a fantasy Joseon hanbok, wearing a black traditional gat hat with beaded strings"
        vibe = VIBE_STRONG_M if strong else VIBE_SOFT_M
    else:
        who = "a beautiful Korean K-pop idol woman as a heavenly seonnyeo fairy in a fantasy hanbok with a flowing translucent cheonui shawl"
        vibe = VIBE_STRONG_F if strong else VIBE_SOFT_F
    return f"{who}, {vibe}, {face}, {hair}, color theme {colors}, holding {item}, {STYLE}."


def monthly_prompt(c, male, month_idx):
    mbti, name, title, face, hair, colors, item = c
    strong = mbti in STRONG
    _, _, outfit = MONTHS[month_idx]
    pose = (POSES_STRONG if strong else POSES_SOFT)[month_idx]
    who = ("the same Korean K-pop idol man as the reference image (same face, same hairstyle: " + hair + "), still wearing the black gat hat"
           if male else
           "the same Korean K-pop idol woman as the reference image (same face, same hairstyle: " + hair + "), with a flowing translucent cheonui shawl")
    vibe = (VIBE_STRONG_M if male else VIBE_STRONG_F) if strong else (VIBE_SOFT_M if male else VIBE_SOFT_F)
    return f"{who}, {outfit}, {pose}, {vibe}, {STYLE}."


def main():
    docs = Path("docs")
    docs.mkdir(exist_ok=True)
    lines = [
        "# 캐릭터 기본 일러스트 프롬프트 (32명)", "",
        "그림 앱에 프롬프트를 그대로 붙여 넣으세요. 같은 대화에서 이어서 만들면 그림체가 잘 맞아요.", "",
        "- **분위기**: T(사고형) 8명은 강하고 섹시한 카리스마형, F(감정형) 8명은 사랑스럽고 다정한 형이에요. (남녀 각각)",
        "- **배경**: 꼭 흰색 단색으로 해주세요. 꽃잎·반짝이는 앱이 애니메이션으로 그려요.",
        "- **파일 이름**: `male_enfp.png`, `female_infj.png` 처럼 정하거나, 채팅으로 \"ENFP 남자\"라고 적어 보내주세요.", "",
    ]
    for male, roster, label in [(True, MALE, "갓 쓴 도령"), (False, FEMALE, "선녀")]:
        lines += [f"## {label} 16명", ""]
        for c in roster:
            vibe = "강렬·섹시" if c[0] in STRONG else "사랑스러움"
            lines += [f"### {c[0]} · {c[2]} {c[1]} ({vibe})",
                      f"파일: `{'male' if male else 'female'}_{c[0].lower()}.png`",
                      "```", base_prompt(c, male), "```", ""]
    (docs / "character_prompts.md").write_text("\n".join(lines), encoding="utf-8")

    for male, roster, label, g in [(True, MALE, "도령", "male"), (False, FEMALE, "선녀", "female")]:
        lines = [
            f"# {label} 월별 일러스트 프롬프트 (16명 × 12개월 = 192장)", "",
            "**만드는 법**",
            "1. 먼저 그 캐릭터의 기본 그림을 그림 앱에 **참고 이미지로 올리세요**. 그래야 얼굴이 같게 나와요.",
            "2. 아래 프롬프트를 월별로 붙여 넣으세요. 매달 옷·표정·얼굴 각도가 달라지도록 짜두었어요.",
            f"3. 파일 이름은 `{g}_enfp_m01.png`(1월) ~ `{g}_enfp_m12.png`(12월) 형식이에요.", "",
            "앱은 이번 달 그림이 있으면 그걸 보여주고, 없으면 기본 그림을 보여줘요.", "",
        ]
        for c in roster:
            vibe = "강렬·섹시" if c[0] in STRONG else "사랑스러움"
            lines += [f"## {c[0]} · {c[2]} {c[1]} ({vibe})", ""]
            for i, (m, mlabel, _) in enumerate(MONTHS):
                lines += [f"**{mlabel}** — 파일: `{g}_{c[0].lower()}_m{m:02d}.png`",
                          "```", monthly_prompt(c, male, i), "```", ""]
        (docs / f"monthly_prompts_{g}.md").write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    main()
