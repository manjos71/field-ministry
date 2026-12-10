import '../design/glass.dart';
import '../design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/publisher_profile_provider.dart';
import '../providers/service_timer_provider.dart';
import '../providers/theme_provider.dart';
import '../config/app_localizations.dart';

/// Widget de calendário para planejamento de horas de serviço
class ServicePlanningCalendar extends ConsumerStatefulWidget {
  const ServicePlanningCalendar({super.key});

  @override
  ConsumerState<ServicePlanningCalendar> createState() =>
      _ServicePlanningCalendarState();
}

class _ServicePlanningCalendarState
    extends ConsumerState<ServicePlanningCalendar> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentMonth = ref.read(selectedCalendarMonthProvider);
      ref
          .read(monthlyServiceTimeProvider.notifier)
          .setMonth(currentMonth.year, currentMonth.month);
      ref
          .read(monthlyPlanProvider.notifier)
          .loadMonth(currentMonth.year, currentMonth.month);
    });
  }

  Future<void> _changeMonth(DateTime newMonth) async {
    ref.read(selectedCalendarMonthProvider.notifier).state = newMonth;
    await Future.wait([
      ref
          .read(monthlyServiceTimeProvider.notifier)
          .setMonth(newMonth.year, newMonth.month),
      ref
          .read(monthlyPlanProvider.notifier)
          .loadMonth(newMonth.year, newMonth.month),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plan = ref.watch(monthlyPlanProvider);
    final profile = ref.watch(publisherProfileProvider);
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);

    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final firstDayOfMonth =
        DateTime(selectedMonth.year, selectedMonth.month, 1);
    final firstWeekday = firstDayOfMonth.weekday; // 1 = Monday, 7 = Sunday

    // Adjust for Sunday start (0) instead of Monday start (1)
    final startOffset = firstWeekday % 7;

    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(Gaps.sm, Gaps.xs, Gaps.sm, Gaps.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  _changeMonth(
                      DateTime(selectedMonth.year, selectedMonth.month - 1));
                },
              ),
              Column(
                children: [
                  AnimatedSwitcher(
                    duration: Motion.medium,
                    switchInCurve: Motion.spring,
                    child: Text(
                      l10n.getMonthName(selectedMonth.month),
                      key: ValueKey(selectedMonth),
                      style: text.titleMedium,
                    ),
                  ),
                  Text('${selectedMonth.year}', style: text.bodySmall),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  _changeMonth(
                      DateTime(selectedMonth.year, selectedMonth.month + 1));
                },
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Resumo: planejado x meta
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gaps.xs),
            child: Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    l10n.planned,
                    '${plan.totalPlannedHours.toStringAsFixed(1)}h',
                    Icons.event_note_rounded,
                  ),
                ),
                const SizedBox(width: Gaps.xs),
                Expanded(
                  child: _buildSummaryItem(
                    l10n.target,
                    '${profile.effectiveTargetHours}h',
                    Icons.flag_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gaps.md),

          // Weekday headers
          Row(
            children: l10n.weekdayAbbreviations
                .map((day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: text.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 4),

          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1,
            ),
            itemCount: startOffset + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startOffset) {
                return const SizedBox();
              }

              final day = index - startOffset + 1;
              final plannedHours = plan.dailyPlans[day] ?? 0;
              final actualHours = plan.dailyActual[day] ?? 0;
              final isToday = _isToday(day);
              final isPast = _isPastDay(day);

              return _DayCell(
                day: day,
                plannedHours: plannedHours,
                actualHours: actualHours,
                isToday: isToday,
                isPast: isPast,
                onTap: () => _showPlanDialog(
                    context, day, plannedHours, actualHours, isPast),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gaps.sm, vertical: 10),
      decoration: ShapeDecoration(
        color: cs.onSurface.withValues(alpha: 0.05),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(Radii.inner(Radii.xl, Gaps.sm)),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: cs.primary),
          const SizedBox(width: Gaps.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: tabularFigures,
                  ),
                ),
                Text(label,
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    final selectedMonth = ref.read(selectedCalendarMonthProvider);
    return selectedMonth.year == now.year &&
        selectedMonth.month == now.month &&
        day == now.day;
  }

  bool _isPastDay(int day) {
    final now = DateTime.now();
    final selectedMonth = ref.read(selectedCalendarMonthProvider);
    final date = DateTime(selectedMonth.year, selectedMonth.month, day);
    return date.isBefore(DateTime(now.year, now.month, now.day));
  }

  void _showPlanDialog(BuildContext context, int day, double currentPlanned,
      double currentActual, bool isPast) {
    final l10n = AppLocalizations.of(context);
    final plannedController = TextEditingController(
      text: currentPlanned > 0 ? currentPlanned.toString() : '',
    );
    final actualController = TextEditingController(
      text: currentActual > 0 ? currentActual.toString() : '',
    );
    final notifier = ref.read(monthlyPlanProvider.notifier);

    showGlassDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.planningDay(day)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: plannedController,
              keyboardType: TextInputType.number,
              autofocus: !isPast,
              decoration: InputDecoration(
                labelText: l10n.plannedHours,
                hintText: l10n.exampleHours,
                border: const OutlineInputBorder(),
                suffixText: l10n.hours.toLowerCase(),
                prefixIcon: const Icon(Icons.event_note),
              ),
            ),
            if (isPast || _isToday(day)) ...[
              const SizedBox(height: 16),
              TextField(
                controller: actualController,
                keyboardType: TextInputType.number,
                autofocus: isPast,
                decoration: InputDecoration(
                  labelText: l10n.actualHours,
                  hintText: l10n.exampleHours,
                  border: const OutlineInputBorder(),
                  suffixText: l10n.hours.toLowerCase(),
                  prefixIcon: const Icon(Icons.check_circle_outline),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (currentPlanned > 0 || currentActual > 0)
            TextButton(
              onPressed: () {
                notifier.removePlanForDay(day);
                // Remover do total mensal quando remover horas realizadas
                notifier.removeActualForDay(day, updateMonthlyTotal: true);
                Navigator.pop(context);
              },
              child:
                  Text(l10n.remove, style: const TextStyle(color: Colors.red)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final planned = double.tryParse(plannedController.text) ?? 0;
              final actual = double.tryParse(actualController.text) ?? 0;
              notifier.setPlanForDay(day, planned);
              if (isPast || _isToday(day)) {
                // Atualizar total mensal com a diferença quando editar manualmente
                notifier.setActualForDay(day, actual, updateMonthlyTotal: true);
              }
              Navigator.pop(context);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends ConsumerWidget {
  final int day;
  final double plannedHours;
  final double actualHours;
  final bool isToday;
  final bool isPast;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.plannedHours,
    required this.actualHours,
    required this.isToday,
    required this.isPast,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasPlanning = plannedHours > 0;
    // Usar a cor selecionada diretamente do provider para garantir visibilidade no tema escuro
    final primaryColor = ref.watch(themeColorProvider);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Determinar se o objetivo foi atingido (apenas para dias passados ou hoje com planejamento)
    final bool canShowResult = (isPast || isToday) && hasPlanning;
    final bool achievedGoal = canShowResult && actualHours >= plannedHours;
    final bool missedGoal =
        canShowResult && actualHours < plannedHours && actualHours > 0;
    final bool noActual = canShowResult && actualHours == 0;

    final cs = Theme.of(context).colorScheme;
    const green = Color(0xFF34C759);
    const red = Color(0xFFFF453A);

    final Color bg = isToday
        ? primaryColor
        : hasPlanning
            ? primaryColor.withValues(alpha: isDarkMode ? 0.26 : 0.16)
            : Colors.transparent;
    final onToday =
        ThemeData.estimateBrightnessForColor(primaryColor) == Brightness.dark
            ? Colors.white
            : const Color(0xFF111114);

    final Color dayColor = isToday
        ? onToday
        : (isPast ? cs.onSurfaceVariant.withValues(alpha: 0.7) : cs.onSurface);
    final Color hoursColor = isToday
        ? onToday
        : achievedGoal
            ? green
            : (missedGoal || noActual)
                ? red
                : cs.primary;

    String fmt(double h) =>
        '${h % 1 == 0 ? h.toStringAsFixed(0) : h.toStringAsFixed(1)}h';

    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        margin: const EdgeInsets.all(2.5),
        decoration: ShapeDecoration(
          color: bg,
          shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(Radii.sm)),
          shadows: isToday
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              day.toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    isToday || hasPlanning ? FontWeight.w700 : FontWeight.w500,
                color: dayColor,
                fontFeatures: tabularFigures,
              ),
            ),
            if (hasPlanning)
              Text(
                canShowResult && actualHours > 0
                    ? fmt(actualHours)
                    : fmt(plannedHours),
                style: TextStyle(
                  fontSize: 9,
                  color: hoursColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
