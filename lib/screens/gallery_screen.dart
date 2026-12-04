import 'package:flutter/material.dart';

import '../characters/character_art.dart';
import '../characters/character_stage.dart';
import '../characters/character_view.dart';
import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../models/profile.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';

/// 32명 캐릭터 도감
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Gender _gender = Gender.female;

  @override
  Widget build(BuildContext context) {
    final list = idolRoster.where((c) => c.gender == _gender).toList();
    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('도령 · 선녀 도감'),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: SegmentedButton<Gender>(
                segments: const [
                  ButtonSegment(value: Gender.female, label: Text('선녀 16')),
                  ButtonSegment(value: Gender.male, label: Text('도령 16')),
                ],
                selected: {_gender},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _gender = s.first),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 30),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final c = list[i];
                  return GestureDetector(
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => _CharacterDetail(character: c))),
                    child: HanjiCard(
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
                      child: Column(
                        children: [
                          Expanded(child: CharacterView(character: c, mood: BuddyMood.good, size: 140)),
                          Text(c.name,
                              style: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700, fontSize: 16)),
                          Text('${c.mbti} · ${c.title}', style: const TextStyle(fontSize: 12, color: Hanok.muted)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CharacterDetail extends StatefulWidget {
  final IdolCharacter character;
  const _CharacterDetail({required this.character});

  @override
  State<_CharacterDetail> createState() => _CharacterDetailState();
}

class _CharacterDetailState extends State<_CharacterDetail> {
  BuddyMood _mood = BuddyMood.great;

  static const _labels = {
    BuddyMood.great: '아주 좋은 날',
    BuddyMood.good: '좋은 날',
    BuddyMood.calm: '무난한 날',
    BuddyMood.care: '위로가 필요한 날',
  };

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(c.name),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
          children: [
            CharacterStage(character: c, mood: _mood, height: 420),
            const SizedBox(height: 14),
            Center(
              child: Text('${c.title} ${c.name}',
                  style: const TextStyle(fontFamily: Hanok.serif, fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            Center(child: Text('${c.mbti} · ${c.intro}', style: const TextStyle(color: Hanok.muted))),
            const SizedBox(height: 20),
            const SectionTitle('운세에 따라 달라지는 모습'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in BuddyMood.values)
                  ChoiceChip(
                    label: Text(_labels[m]!),
                    selected: _mood == m,
                    onSelected: (_) => setState(() => _mood = m),
                  ),
              ],
            ),
            if (CharacterArt.monthlyOf(c).isNotEmpty) ...[
              const SizedBox(height: 26),
              const SectionTitle('월별 화보'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.7,
                children: [
                  for (final e in CharacterArt.monthlyOf(c).entries)
                    HanjiCard(
                      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                      child: Column(
                        children: [
                          Expanded(child: Image.asset(e.value, fit: BoxFit.contain)),
                          const SizedBox(height: 4),
                          Text('${e.key}월',
                              style: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
