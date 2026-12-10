import '../design/glass.dart';
import '../design/tokens.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/territory_provider.dart';
import '../providers/service_timer_provider.dart';
import '../providers/publisher_profile_provider.dart';
import 'package:field_ministry/services/service_report_service.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_localizations.dart';
import '../widgets/monthly_stats_chart.dart';

class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            Gaps.md, Gaps.xs, Gaps.md, Gaps.tabBarClearance),
        child: Column(
          children: [
            _ServiceTimerCard(),
            SizedBox(height: 16),
            MonthlyStatsChart(),
            SizedBox(height: 12),
            _LastThreeMonthsTotalsCard(),
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _LastThreeMonthsTotalsCard extends ConsumerWidget {
  const _LastThreeMonthsTotalsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statsAsync = ref.watch(monthlyStatsByMonthsProvider(3));

    return statsAsync.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (stats) {
        if (stats.isEmpty) return const SizedBox.shrink();

        final totalHours =
            stats.fold<double>(0, (sum, item) => sum + item.hours);
        final totalRevisits =
            stats.fold<int>(0, (sum, item) => sum + item.returnVisits);
        final totalBibleStudies =
            stats.fold<int>(0, (sum, item) => sum + item.bibleStudies);
        final totalVisitedHouses =
            stats.fold<int>(0, (sum, item) => sum + item.visitedHouses);

        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _lastThreeMonthsTitle(context),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...stats.map((item) {
                  final monthLabel = l10n.getMonthName(item.month);
                  final shortMonth = monthLabel.length >= 3
                      ? monthLabel.substring(0, 3).toLowerCase()
                      : monthLabel.toLowerCase();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$shortMonth/${item.year}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          alignment: WrapAlignment.end,
                          children: [
                            Text('${item.hours.toStringAsFixed(1)}h'),
                            Text(
                                '${item.returnVisits} ${l10n.returnVisit.toLowerCase()}'),
                            Text('${item.bibleStudies} estudos'),
                            Text(
                                '${item.visitedHouses} ${_housesVisitedLabel(context)}'),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.total,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      alignment: WrapAlignment.end,
                      children: [
                        Text(
                          '${totalHours.toStringAsFixed(1)}h',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$totalRevisits ${l10n.returnVisit.toLowerCase()}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$totalBibleStudies estudos',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$totalVisitedHouses ${_housesVisitedLabel(context)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _housesVisitedLabel(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    switch (languageCode) {
      case 'en':
        return 'houses';
      case 'es':
        return 'casas';
      case 'de':
        return 'Haeuser';
      case 'fr':
        return 'maisons';
      case 'it':
        return 'case';
      case 'ru':
        return 'domov';
      case 'pt':
      default:
        return 'casas';
    }
  }

  String _lastThreeMonthsTitle(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    switch (languageCode) {
      case 'en':
        return 'Last 3 months';
      case 'es':
        return 'Ultimos 3 meses';
      case 'de':
        return 'Letzte 3 Monate';
      case 'fr':
        return '3 derniers mois';
      case 'it':
        return 'Ultimi 3 mesi';
      case 'ru':
        return 'Poslednie 3 mesyatsa';
      case 'pt':
      default:
        return 'Últimos 3 meses';
    }
  }
}

class _ServiceTimerCard extends ConsumerWidget {
  const _ServiceTimerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(serviceTimerProvider);
    final notifier = ref.read(serviceTimerProvider.notifier);
    final monthlyNotifier = ref.read(monthlyServiceTimeProvider.notifier);
    final monthlyPlanNotifier = ref.read(monthlyPlanProvider.notifier);

    final duration = (session.startTime != null && session.endTime != null)
        ? session.duration
        : null;
    final text = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.all(Gaps.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cabeçalho do cronômetro
          Row(
            children: [
              Icon(Icons.timer_rounded,
                  color: Theme.of(context).colorScheme.primary, size: 20),
              const SizedBox(width: Gaps.xs),
              Expanded(child: Text(l10n.serviceTimer, style: text.titleMedium)),
              AnimatedSwitcher(
                duration: Motion.medium,
                switchInCurve: Motion.spring,
                child: duration == null
                    ? const SizedBox.shrink()
                    : StatusPill(
                        key: ValueKey(duration.inMinutes),
                        label:
                            '${duration.inHours}h ${(duration.inMinutes % 60).toString().padLeft(2, '0')}min',
                        color: const Color(0xFF34C759),
                      ),
              ),
            ],
          ),
          const SizedBox(height: Gaps.md),
          Row(
            children: [
              Expanded(
                child: _TimeInputButton(
                  label: l10n.start,
                  time: session.startTime,
                  color: const Color(0xFF34C759),
                  onTap: () => notifier.setStartTime(DateTime.now()),
                  onLongPress: () async {
                    final now = DateTime.now();
                    final time = await showTimePicker(
                      context: context,
                      initialTime:
                          TimeOfDay.fromDateTime(session.startTime ?? now),
                    );
                    if (time != null) {
                      final newDate = DateTime(
                          now.year, now.month, now.day, time.hour, time.minute);
                      notifier.setStartTime(newDate);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeInputButton(
                  label: l10n.end,
                  time: session.endTime,
                  color: const Color(0xFFFF453A),
                  onTap: () => notifier.setEndTime(DateTime.now()),
                  onLongPress: () async {
                    final now = DateTime.now();
                    final time = await showTimePicker(
                      context: context,
                      initialTime:
                          TimeOfDay.fromDateTime(session.endTime ?? now),
                    );
                    if (time != null) {
                      final newDate = DateTime(
                          now.year, now.month, now.day, time.hour, time.minute);
                      notifier.setEndTime(newDate);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: Gaps.lg),
          // Buttons Row
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: (session.startTime != null &&
                          session.endTime != null)
                      ? () async {
                          // Soma apenas o tempo ainda não registrado
                          // (intervalos coincidentes não duplicam horas)
                          await monthlyNotifier.addInterval(
                              session.startTime!, session.endTime!);
                          final sel = ref.read(selectedCalendarMonthProvider);
                          await monthlyPlanNotifier.loadMonth(
                              sel.year, sel.month);

                          // Reset session
                          await notifier.reset();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.timeAddedToMonth),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.add_rounded),
                  label: FittedBox(child: Text(l10n.add, maxLines: 1)),
                  style: FilledButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      (session.startTime != null && session.endTime != null)
                          ? () => _generateReport(context, ref)
                          : null,
                  icon: const Icon(Icons.ios_share_rounded),
                  label: FittedBox(child: Text(l10n.report, maxLines: 1)),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Reset Button
          TextButton.icon(
            onPressed: (session.startTime != null || session.endTime != null)
                ? () => notifier.reset()
                : null,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.clearSession),
          ),
        ],
      ),
    );
  }

  Future<void> _generateReport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(serviceTimerProvider);
    final elapsed = session.duration;

    // Collect data
    final territories = ref.read(territoriesProvider).asData?.value ?? [];

    final report = ServiceReportService.collectSessionData(
      territories: territories,
      sessionStart: session.startTime!,
      workTime: elapsed,
    );

    final message = ServiceReportService.generateReport(
      workTime: report.workTime,
      totalVisits: report.totalVisits,
      notHomeCount: report.notHomeCount,
      interestedCount: report.interestedCount,
      otherStatusCount: report.otherStatusCount,
      fieldServiceReportLabel: l10n.fieldServiceReport,
      timeWorkedLabel: l10n.timeWorked,
      totalVisitsLabel: l10n.totalVisits,
      breakdownLabel: l10n.breakdown,
      notHomeLabel: l10n.notHome,
      interestedLabel: l10n.interested,
      othersLabel: l10n.others,
      generatedAtLabel: l10n
          .generatedAt(DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())),
    );

    if (context.mounted) {
      showGlassDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.serviceReport),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: SelectableText(message),
                ),
                const SizedBox(height: 16),
                Text('${l10n.share}:',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.share,
                          size: 16, color: Colors.green),
                      label: const Text('WhatsApp'),
                      onPressed: () {
                        Share.share(message);
                      },
                    ),
                    if (kIsWeb)
                      ActionChip(
                        avatar: const Icon(Icons.download,
                            size: 16, color: Colors.blue),
                        label: Text(l10n.exportCsv),
                        onPressed: () async {
                          final db =
                              await ref.read(databaseServiceProvider.future);
                          final fields = db
                                  .getSetting<List<dynamic>>(
                                      'csv_export_fields')
                                  ?.cast<String>() ??
                              [];
                          final csv = ServiceReportService.generateNotHomeCSV(
                              report.notHomeAddresses, fields);
                          ServiceReportService.downloadCSV(
                              csv, 'nao_em_casa.csv');
                        },
                      ),
                    if (!kIsWeb)
                      ActionChip(
                        avatar: const Icon(Icons.table_chart,
                            size: 16, color: Colors.blue),
                        label: Text(l10n.csvNotHome),
                        onPressed: () async {
                          final db =
                              await ref.read(databaseServiceProvider.future);
                          final fields = db
                                  .getSetting<List<dynamic>>(
                                      'csv_export_fields')
                                  ?.cast<String>() ??
                              [];

                          final csv = ServiceReportService.generateNotHomeCSV(
                              report.notHomeAddresses, fields);

                          // Save to temp file and share
                          final directory =
                              await Directory.systemTemp.createTemp();
                          final file =
                              File('${directory.path}/nao_em_casa.csv');
                          await file.writeAsString(csv);

                          await Share.shareXFiles([XFile(file.path)],
                              text: l10n.csvNotHome);
                        },
                      ),
                    // Exportar como Texto (CSV)
                    ActionChip(
                      avatar: const Icon(Icons.text_snippet,
                          size: 16, color: Colors.teal),
                      label: const Text('Texto CSV'),
                      onPressed: () async {
                        final db =
                            await ref.read(databaseServiceProvider.future);
                        final fields = db
                                .getSetting<List<dynamic>>('csv_export_fields')
                                ?.cast<String>() ??
                            [];
                        final csv = ServiceReportService.generateNotHomeCSV(
                            report.notHomeAddresses, fields);
                        // Share directly as plain text (importable as CSV)
                        Share.share(csv, subject: 'Não em casa - CSV');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.close),
            ),
          ],
        ),
      );
    }
  }
}

class _TimeInputButton extends StatelessWidget {
  final String label;
  final DateTime? time;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _TimeInputButton({
    required this.label,
    required this.time,
    required this.color,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final has = time != null;
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.spring,
        padding:
            const EdgeInsets.symmetric(vertical: Gaps.md, horizontal: Gaps.sm),
        decoration: ShapeDecoration(
          color: color.withValues(alpha: has ? (isDark ? 0.22 : 0.14) : 0.07),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(Radii.inner(Radii.xl, Gaps.xs)),
            side: BorderSide(color: color.withValues(alpha: has ? 0.45 : 0.18)),
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: text.labelMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              has ? DateFormat('HH:mm').format(time!) : '--:--',
              style: text.headlineLarge?.copyWith(
                fontFeatures: tabularFigures,
                color:
                    has ? null : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
