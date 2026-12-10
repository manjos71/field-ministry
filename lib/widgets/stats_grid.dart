import 'package:flutter/material.dart';
import '../config/app_localizations.dart';
import '../design/glass.dart';
import '../design/tokens.dart';

/// Card de estatística reutilizável
class StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const StatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassCard(
      radius: Radii.lg,
      padding: const EdgeInsets.all(Gaps.sm),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: ShapeDecoration(
              color: color.withValues(alpha: 0.16),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(Radii.inner(Radii.lg, Gaps.sm)),
              ),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: Gaps.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
                Text(
                  title,
                  style: text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid de estatísticas
class StatsGrid extends StatelessWidget {
  final int territoriesCount;
  final int interestedCount;
  final int visitsCount;

  const StatsGrid({
    super.key,
    required this.territoriesCount,
    required this.interestedCount,
    required this.visitsCount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: Gaps.sm,
      mainAxisSpacing: Gaps.sm,
      childAspectRatio: 2.3,
      padding: EdgeInsets.zero,
      children: [
        StatCard(
          icon: Icons.map_rounded,
          title: l10n.territoriesCount,
          value: territoriesCount.toString(),
          color: const Color(0xFF0A84FF),
        ),
        StatCard(
          icon: Icons.star_rounded,
          title: l10n.interestedCount,
          value: interestedCount.toString(),
          color: const Color(0xFFFF9F0A),
        ),
        StatCard(
          icon: Icons.history_rounded,
          title: l10n.visitsCount,
          value: visitsCount.toString(),
          color: const Color(0xFF34C759),
        ),
        StatCard(
          icon: Icons.today_rounded,
          title: l10n.today,
          value: DateTime.now().day.toString(),
          color: const Color(0xFFAF52DE),
        ),
      ],
    );
  }
}
