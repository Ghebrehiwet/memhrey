// lib/widgets/achieve_tile.dart
import 'package:flutter/material.dart';

class AchieveTile extends StatelessWidget {
  final String id;
  final bool unlocked;

  const AchieveTile({super.key, required this.id, required this.unlocked});

  // Each entry has a Tigrigna line and an English line, shown on separate rows
  // so nothing gets cut off on narrow phones.
  static const _meta = {
    'level1_complete': {
      'icon': '🔤',
      'ti': 'መምህር ፊደላት',
      'en': 'Alphabet Master',
      'desc_ti': 'ደረጃ 1 ወዲእኩም',
      'desc_en': 'Completed Level 1',
    },
    'level2_complete': {
      'icon': '📝',
      'ti': 'ናይ ቃላት ብልሓተኛ',
      'en': 'Word Wizard',
      'desc_ti': 'ደረጃ 2 ወዲእኩም',
      'desc_en': 'Completed Level 2',
    },
    'level3_complete': {
      'icon': '💬',
      'ti': 'ናይ ምሉእ ሓሳባት ምኩር',
      'en': 'Sentence Sage',
      'desc_ti': 'ደረጃ 3 ወዲእኩም',
      'desc_en': 'Completed Level 3',
    },
    'all_levels_complete': {
      'icon': '🏆',
      'ti': 'ጎብለል ትግርኛ',
      'en': 'Tigrigna Champion',
      'desc_ti': 'ኩሎም ደረጃታት ወዲእኩም',
      'desc_en': 'Completed all levels!',
    },
    'xp_100': {'icon': '⭐', 'ti': '100 XP', 'en': '', 'desc_ti': '100 XP ኣኪብኩም', 'desc_en': 'Earned 100 XP'},
    'xp_500': {'icon': '🌟', 'ti': '500 XP', 'en': '', 'desc_ti': '500 XP ኣኪብኩም', 'desc_en': 'Earned 500 XP'},
    'xp_1000': {'icon': '💫', 'ti': '1000 XP', 'en': '', 'desc_ti': '1000 XP ኣኪብኩም', 'desc_en': 'Earned 1000 XP'},
  };

  @override
  Widget build(BuildContext context) {
    final m = _meta[id] ?? {'icon': '🎯', 'ti': id, 'en': '', 'desc_ti': '', 'desc_en': ''};
    final en = m['en']!;
    return Opacity(
      opacity: unlocked ? 1.0 : 0.45,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: unlocked ? const Color(0xFFFFF9C4) : Colors.grey[100],
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: unlocked ? const Color(0xFFFFD54F) : Colors.grey[300]!),
        ),
        child: Row(
          children: [
            Text(m['icon']!, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            // Expanded lets the text wrap instead of being cut off.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m['ti']!,
                      style: const TextStyle(fontFamily: 'AbyssinicaSIL', fontWeight: FontWeight.bold, fontSize: 15)),
                  if (en.isNotEmpty)
                    Text(en, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text('${m['desc_ti']} · ${m['desc_en']}',
                      style: TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.grey[700], fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(unlocked ? Icons.check_circle : Icons.lock_outline,
                color: unlocked ? const Color(0xFFFFB300) : Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}