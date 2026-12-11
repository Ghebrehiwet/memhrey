// lib/widgets/xp_summary_card.dart
//
// Summary shown at the top of the Achievements page: total XP, progress to
// the next XP badge, streak, and how many achievements are unlocked.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/progress_provider.dart';

class XpSummaryCard extends StatelessWidget {
  const XpSummaryCard({super.key});

  static const _milestones = [100, 500, 1000];
  static const _totalAchievements = 7;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressProvider>();
    final xp = p.totalXP;
    final next = _milestones.firstWhere((m) => xp < m, orElse: () => -1);
    final prev = next == -1 ? 1000 : _milestones.lastWhere((m) => m <= xp, orElse: () => 0);
    final progress = next == -1 ? 1.0 : ((xp - prev) / (next - prev)).clamp(0.0, 1.0);
    final unlocked = p.achievements.length.clamp(0, _totalAchievements);

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF5C6BC0), Color(0xFF3949AB)]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // XP on its own line, streak on the next: nothing shares a row with
          // long text, so it can't overflow on narrow phones.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('⭐', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('$xp XP',
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold, height: 1)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('🔥 ${p.streak} · ማዓልታዊ ዘየቋርጽ ዓወት · Day streak',
              style: const TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.white, fontSize: 13)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD54F)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            next == -1 ? 'All XP badges earned!' : '${next - xp} XP to the $next XP badge',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text('🏅 $unlocked / $_totalAchievements ዓወታት · achievements unlocked',
              style: const TextStyle(fontFamily: 'AbyssinicaSIL', color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}