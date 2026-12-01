import 'package:flutter/material.dart';

import '../models/profile.dart';

enum HairStyle { neat, curtain, sidePart, messy, bun, braid, twinBuns, longFlow }

enum EyeStyle { round, sharp, gentle, smile }

enum Accessory { fan, scroll, brush, flute, flower, lantern, norigae, moon, star, peach }

/// MBTI·성별마다 하나씩, 모두 32명의 아이돌 캐릭터.
/// 남자는 갓을 쓴 도령, 여자는 천의(하늘하늘한 숄)를 두른 선녀예요.
class IdolCharacter {
  final String mbti;
  final Gender gender;
  final String name;
  final String title;
  final String intro;
  final Color top; // 저고리
  final Color bottom; // 바지 / 치마
  final Color accent; // 고름·댕기·갓끈 구슬
  final Color shawl; // 선녀의 천의 (도령은 쾌자 띠 색)
  final HairStyle hair;
  final EyeStyle eyes;
  final Accessory item;
  final bool saekdong; // 색동 소매

  const IdolCharacter({
    required this.mbti,
    required this.gender,
    required this.name,
    required this.title,
    required this.intro,
    required this.top,
    required this.bottom,
    required this.accent,
    required this.shawl,
    required this.hair,
    required this.eyes,
    required this.item,
    this.saekdong = false,
  });

  bool get energetic => mbti.startsWith('E');
  bool get isMale => gender == Gender.male;
}

// 전통 색 팔레트
const _namsaek = Color(0xFF243A6B); // 남색
const _jjok = Color(0xFF3D5A98); // 쪽빛
const _meok = Color(0xFF33323A); // 먹
const _okSaek = Color(0xFF9FD8C8); // 옥색
const _cheongrok = Color(0xFF2F8A7B); // 청록
const _yeondu = Color(0xFFB5D98A); // 연두
const _dahong = Color(0xFFE2574C); // 다홍
const _hong = Color(0xFFB8382F); // 홍
const _yeonPink = Color(0xFFF7BCCB); // 연분홍
const _jinPink = Color(0xFFE6698A); // 진분홍
const _norang = Color(0xFFF4C74F); // 노랑
const _hwangto = Color(0xFFC98E43); // 황토
const _hin = Color(0xFFF8F4EA); // 흰
const _yeonBora = Color(0xFFC3B1EA); // 연보라
const _bora = Color(0xFF7C5DB0); // 보라
const _haneul = Color(0xFFA6D1F0); // 하늘
const _juhwang = Color(0xFFF2934F); // 주황
const _geum = Color(0xFFDDA83F); // 금
const _hoecheong = Color(0xFF7086A8); // 회청
const _eun = Color(0xFFD3D8E0); // 은

const idolRoster = <IdolCharacter>[
  // ───────── 갓 쓴 도령 16명 ─────────
  IdolCharacter(mbti: 'INTJ', gender: Gender.male, name: '서휘', title: '책사 도령',
      intro: '열 수 앞을 내다보는 냉철한 전략가',
      top: _namsaek, bottom: _meok, accent: _geum, shawl: _geum,
      hair: HairStyle.sidePart, eyes: EyeStyle.sharp, item: Accessory.scroll),
  IdolCharacter(mbti: 'INTP', gender: Gender.male, name: '이안', title: '궁리 도령',
      intro: '하늘의 별자리도 계산해버리는 호기심 천재',
      top: _hoecheong, bottom: _hin, accent: _okSaek, shawl: _okSaek,
      hair: HairStyle.messy, eyes: EyeStyle.gentle, item: Accessory.star),
  IdolCharacter(mbti: 'ENTJ', gender: Gender.male, name: '강율', title: '장군 도령',
      intro: '무대 위에서도 팀을 이끄는 타고난 리더',
      top: _hong, bottom: _meok, accent: _geum, shawl: _geum,
      hair: HairStyle.neat, eyes: EyeStyle.sharp, item: Accessory.fan),
  IdolCharacter(mbti: 'ENTP', gender: Gender.male, name: '하랑', title: '재담꾼 도령',
      intro: '말 한마디로 장터를 들썩이게 하는 입담꾼',
      top: _juhwang, bottom: _jjok, accent: _norang, shawl: _norang,
      hair: HairStyle.messy, eyes: EyeStyle.smile, item: Accessory.fan),
  IdolCharacter(mbti: 'INFJ', gender: Gender.male, name: '윤슬', title: '선비 도령',
      intro: '마음을 꿰뚫어 보는 다정한 선비',
      top: _okSaek, bottom: _hin, accent: _jjok, shawl: _jjok,
      hair: HairStyle.curtain, eyes: EyeStyle.gentle, item: Accessory.brush),
  IdolCharacter(mbti: 'INFP', gender: Gender.male, name: '은호', title: '시인 도령',
      intro: '꽃잎 하나에도 시를 짓는 낭만 시인',
      top: _yeonBora, bottom: _hin, accent: _yeonPink, shawl: _yeonPink,
      hair: HairStyle.curtain, eyes: EyeStyle.gentle, item: Accessory.flower),
  IdolCharacter(mbti: 'ENFJ', gender: Gender.male, name: '태오', title: '풍류 도령',
      intro: '대금 한 곡으로 모두를 하나로 만드는 리더',
      top: _cheongrok, bottom: _hin, accent: _dahong, shawl: _dahong,
      hair: HairStyle.sidePart, eyes: EyeStyle.smile, item: Accessory.flute),
  IdolCharacter(mbti: 'ENFP', gender: Gender.male, name: '도윤', title: '한량 도령',
      intro: '어디서든 축제를 만드는 해맑은 자유인',
      top: _norang, bottom: _jjok, accent: _dahong, shawl: _dahong,
      hair: HairStyle.messy, eyes: EyeStyle.round, item: Accessory.lantern),
  IdolCharacter(mbti: 'ISTJ', gender: Gender.male, name: '정헌', title: '규율 도령',
      intro: '약속은 꼭 지키는 믿음직한 모범생',
      top: _jjok, bottom: _hoecheong, accent: _hin, shawl: _hin,
      hair: HairStyle.neat, eyes: EyeStyle.round, item: Accessory.scroll),
  IdolCharacter(mbti: 'ISFJ', gender: Gender.male, name: '해온', title: '다정 도령',
      intro: '아픈 친구 곁을 지키는 따뜻한 수호자',
      top: _haneul, bottom: _hin, accent: _yeonPink, shawl: _yeonPink,
      hair: HairStyle.curtain, eyes: EyeStyle.gentle, item: Accessory.norigae),
  IdolCharacter(mbti: 'ESTJ', gender: Gender.male, name: '무진', title: '관아 도령',
      intro: '척척 정리하고 앞장서는 든든한 반장',
      top: _meok, bottom: _hong, accent: _geum, shawl: _hong,
      hair: HairStyle.neat, eyes: EyeStyle.sharp, item: Accessory.scroll),
  IdolCharacter(mbti: 'ESFJ', gender: Gender.male, name: '지후', title: '잔치 도령',
      intro: '모두를 챙기는 잔칫집 분위기 메이커',
      top: _yeonPink, bottom: _jjok, accent: _norang, shawl: _norang,
      hair: HairStyle.sidePart, eyes: EyeStyle.smile, item: Accessory.lantern),
  IdolCharacter(mbti: 'ISTP', gender: Gender.male, name: '류한', title: '장인 도령',
      intro: '말보다 손이 빠른 쿨한 장인',
      top: _hwangto, bottom: _meok, accent: _cheongrok, shawl: _cheongrok,
      hair: HairStyle.messy, eyes: EyeStyle.sharp, item: Accessory.flute),
  IdolCharacter(mbti: 'ISFP', gender: Gender.male, name: '소운', title: '화공 도령',
      intro: '구름과 꽃을 그리는 조용한 화가',
      top: _yeondu, bottom: _hin, accent: _yeonBora, shawl: _yeonBora,
      hair: HairStyle.curtain, eyes: EyeStyle.gentle, item: Accessory.brush),
  IdolCharacter(mbti: 'ESTP', gender: Gender.male, name: '범준', title: '무사 도령',
      intro: '바람처럼 달리는 용감한 무사',
      top: _dahong, bottom: _meok, accent: _eun, shawl: _eun,
      hair: HairStyle.sidePart, eyes: EyeStyle.sharp, item: Accessory.norigae),
  IdolCharacter(mbti: 'ESFP', gender: Gender.male, name: '라온', title: '광대 도령',
      intro: '부채춤 한 판에 모두를 웃게 하는 센터',
      top: _dahong, bottom: _jjok, accent: _norang, shawl: _norang,
      hair: HairStyle.messy, eyes: EyeStyle.smile, item: Accessory.fan, saekdong: true),

  // ───────── 선녀 16명 ─────────
  IdolCharacter(mbti: 'INTJ', gender: Gender.female, name: '월하', title: '달빛 선녀',
      intro: '달빛 아래 모든 길을 꿰고 있는 지혜의 선녀',
      top: _eun, bottom: _namsaek, accent: _geum, shawl: _yeonBora,
      hair: HairStyle.longFlow, eyes: EyeStyle.sharp, item: Accessory.moon),
  IdolCharacter(mbti: 'INTP', gender: Gender.female, name: '성하', title: '별빛 선녀',
      intro: '별을 세다 새 별자리를 만든 엉뚱한 천재',
      top: _haneul, bottom: _jjok, accent: _geum, shawl: _okSaek,
      hair: HairStyle.braid, eyes: EyeStyle.gentle, item: Accessory.star),
  IdolCharacter(mbti: 'ENTJ', gender: Gender.female, name: '홍련', title: '봉황 선녀',
      intro: '하늘 궁궐을 이끄는 카리스마 리더',
      top: _geum, bottom: _hong, accent: _hong, shawl: _dahong,
      hair: HairStyle.bun, eyes: EyeStyle.sharp, item: Accessory.fan),
  IdolCharacter(mbti: 'ENTP', gender: Gender.female, name: '나래', title: '바람 선녀',
      intro: '바람을 타고 세상 소식을 모으는 재치꾼',
      top: _okSaek, bottom: _cheongrok, accent: _norang, shawl: _norang,
      hair: HairStyle.twinBuns, eyes: EyeStyle.smile, item: Accessory.fan),
  IdolCharacter(mbti: 'INFJ', gender: Gender.female, name: '은하', title: '은하 선녀',
      intro: '말없이 마음을 알아주는 신비로운 선녀',
      top: _yeonBora, bottom: _bora, accent: _haneul, shawl: _haneul,
      hair: HairStyle.longFlow, eyes: EyeStyle.gentle, item: Accessory.star),
  IdolCharacter(mbti: 'INFP', gender: Gender.female, name: '이슬', title: '이슬 선녀',
      intro: '새벽 이슬로 꽃을 깨우는 꿈꾸는 선녀',
      top: _hin, bottom: _okSaek, accent: _jinPink, shawl: _yeonPink,
      hair: HairStyle.braid, eyes: EyeStyle.gentle, item: Accessory.flower),
  IdolCharacter(mbti: 'ENFJ', gender: Gender.female, name: '다솜', title: '햇살 선녀',
      intro: '모두를 비추는 따스한 햇살 리더',
      top: _norang, bottom: _dahong, accent: _hong, shawl: _yeonPink,
      hair: HairStyle.bun, eyes: EyeStyle.smile, item: Accessory.norigae),
  IdolCharacter(mbti: 'ENFP', gender: Gender.female, name: '아라', title: '꽃바람 선녀',
      intro: '가는 곳마다 꽃을 피우는 해맑은 선녀',
      top: _yeonPink, bottom: _yeondu, accent: _dahong, shawl: _norang,
      hair: HairStyle.twinBuns, eyes: EyeStyle.round, item: Accessory.flower),
  IdolCharacter(mbti: 'ISTJ', gender: Gender.female, name: '정연', title: '학 선녀',
      intro: '학처럼 단정하고 성실한 선녀',
      top: _hin, bottom: _jjok, accent: _hong, shawl: _eun,
      hair: HairStyle.bun, eyes: EyeStyle.round, item: Accessory.scroll),
  IdolCharacter(mbti: 'ISFJ', gender: Gender.female, name: '소담', title: '구름 선녀',
      intro: '포근한 구름처럼 곁을 지키는 선녀',
      top: _haneul, bottom: _hin, accent: _jinPink, shawl: _yeonPink,
      hair: HairStyle.braid, eyes: EyeStyle.gentle, item: Accessory.peach),
  IdolCharacter(mbti: 'ESTJ', gender: Gender.female, name: '가온', title: '단청 선녀',
      intro: '하늘 궁궐의 살림을 척척 해내는 해결사',
      top: _cheongrok, bottom: _hong, accent: _geum, shawl: _geum,
      hair: HairStyle.bun, eyes: EyeStyle.sharp, item: Accessory.fan),
  IdolCharacter(mbti: 'ESFJ', gender: Gender.female, name: '도화', title: '복사꽃 선녀',
      intro: '복숭아 잔치를 여는 다정한 안주인',
      top: _yeonPink, bottom: _jinPink, accent: _cheongrok, shawl: _hin,
      hair: HairStyle.bun, eyes: EyeStyle.smile, item: Accessory.peach),
  IdolCharacter(mbti: 'ISTP', gender: Gender.female, name: '서리', title: '서리 선녀',
      intro: '차갑지만 솜씨 좋은 겨울 선녀',
      top: _eun, bottom: _hoecheong, accent: _jjok, shawl: _haneul,
      hair: HairStyle.longFlow, eyes: EyeStyle.sharp, item: Accessory.flute),
  IdolCharacter(mbti: 'ISFP', gender: Gender.female, name: '연우', title: '연꽃 선녀',
      intro: '연못에서 노래하는 섬세한 예술가',
      top: _yeonPink, bottom: _okSaek, accent: _cheongrok, shawl: _yeondu,
      hair: HairStyle.braid, eyes: EyeStyle.gentle, item: Accessory.flower),
  IdolCharacter(mbti: 'ESTP', gender: Gender.female, name: '노을', title: '노을 선녀',
      intro: '하늘을 붉게 물들이는 열정 선녀',
      top: _juhwang, bottom: _bora, accent: _geum, shawl: _dahong,
      hair: HairStyle.twinBuns, eyes: EyeStyle.sharp, item: Accessory.lantern),
  IdolCharacter(mbti: 'ESFP', gender: Gender.female, name: '채운', title: '채운 선녀',
      intro: '오색 구름을 타고 노래하는 무대 체질',
      top: _hin, bottom: _dahong, accent: _jjok, shawl: _norang,
      hair: HairStyle.twinBuns, eyes: EyeStyle.smile, item: Accessory.fan, saekdong: true),
];

IdolCharacter characterFor(String mbti, Gender gender) => idolRoster.firstWhere(
      (c) => c.mbti == mbti.toUpperCase() && c.gender == gender,
      orElse: () => idolRoster.firstWhere((c) => c.gender == gender),
    );
