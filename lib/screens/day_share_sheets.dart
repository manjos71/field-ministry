import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../config/app_localizations.dart';
import '../design/glass.dart';
import '../design/tokens.dart';
import '../models/models.dart';
import '../providers/territory_provider.dart';
import '../services/day_share_service.dart';

/// Abre a folha para compartilhar as casas do dia com um companheiro.
Future<void> showShareDaySheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ShareDaySheet(),
  );
}

/// Abre a folha para importar as casas enviadas por um companheiro.
Future<void> showImportSharedSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ImportSharedSheet(),
  );
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(Gaps.sm),
      decoration: ShapeDecoration(
        color: const Color(0xFF34C759).withValues(alpha: 0.12),
        shape: squircle(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, size: 20, color: Color(0xFF34C759)),
          const SizedBox(width: Gaps.xs),
          Expanded(
            child: Text(
              l10n.shareDayPrivacy,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lista resumida (território › ruas › números) usada nas duas folhas.
class _SharedPreview extends StatelessWidget {
  const _SharedPreview({
    required this.data,
    this.selected,
    this.onToggle,
  });

  final SharedDay data;
  final Set<String>? selected;
  final void Function(String id, bool value)? onToggle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        for (final t in data.territories)
          GlassCard(
            radius: Radii.lg,
            padding: const EdgeInsets.all(Gaps.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (onToggle != null && t.id != null)
                      Checkbox(
                        value: selected!.contains(t.id),
                        onChanged: (v) => onToggle!(t.id!, v ?? false),
                      ),
                    Expanded(
                      child: Text(
                        t.neighborhood?.isNotEmpty == true
                            ? '${t.name} · ${t.neighborhood}'
                            : t.name,
                        style: text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(l10n.housesCount(t.houseCount), style: text.bodySmall),
                  ],
                ),
                const SizedBox(height: Gaps.xxs),
                for (final s in t.streets)
                  Padding(
                    padding: const EdgeInsets.only(top: Gaps.xxs),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '${s.name}: ',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text: s.houses
                              .map((h) => '${h.number} ${h.status.icon}')
                              .join('  '),
                        ),
                      ]),
                      style: text.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ShareDaySheet extends ConsumerStatefulWidget {
  const _ShareDaySheet();

  @override
  ConsumerState<_ShareDaySheet> createState() => _ShareDaySheetState();
}

class _ShareDaySheetState extends ConsumerState<_ShareDaySheet> {
  /// Só o dia corrente pode ser compartilhado.
  final DateTime _day = DateTime.now();
  Set<String>? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final territories = ref.watch(territoriesProvider).value ?? const [];
    final all = DayShareService.build(territories, _day);
    _selected ??= all.territories.map((t) => t.id!).toSet();
    final chosen =
        DayShareService.build(territories, _day, territoryIds: _selected);
    final locale = Localizations.localeOf(context).toString();
    final dateLabel = DateFormat.yMMMMd(locale).format(_day);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.shareDayTitle, style: text.headlineSmall),
          const SizedBox(height: Gaps.sm),
          Row(
            children: [
              const Icon(Icons.today_rounded, size: 18),
              const SizedBox(width: Gaps.xs),
              Text(dateLabel, style: text.titleMedium),
            ],
          ),
          const SizedBox(height: Gaps.sm),
          const _PrivacyNote(),
          const SizedBox(height: Gaps.sm),
          if (all.territories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Gaps.xl),
              child: Text(
                l10n.shareDayEmpty,
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
            )
          else
            _SharedPreview(
              data: all,
              selected: _selected,
              onToggle: (id, v) => setState(() {
                v ? _selected!.add(id) : _selected!.remove(id);
              }),
            ),
          const SizedBox(height: Gaps.md),
          FilledButton.icon(
            onPressed: chosen.houseCount == 0
                ? null
                : () async {
                    final shortDate = DateFormat.yMd(locale).format(_day);
                    final message =
                        '${l10n.shareDayMessage(shortDate, chosen.houseCount)}'
                        '\n\n${DayShareService.encode(chosen)}';
                    await Share.share(message, subject: l10n.shareDayTitle);
                  },
            icon: const Icon(Icons.ios_share_rounded),
            label: Text(
                '${l10n.shareAction} · ${l10n.housesCount(chosen.houseCount)}'),
          ),
        ],
      ),
    );
  }
}

class _ImportSharedSheet extends ConsumerStatefulWidget {
  const _ImportSharedSheet();

  @override
  ConsumerState<_ImportSharedSheet> createState() =>
      _ImportSharedSheetState();
}

class _ImportSharedSheetState extends ConsumerState<_ImportSharedSheet> {
  SharedDay? _data;
  bool _invalid = false;
  bool _busy = false;

  Future<void> _paste() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final data = DayShareService.decode(clip?.text ?? '');
    setState(() {
      _data = data;
      _invalid = data == null;
    });
  }

  Future<void> _import() async {
    final data = _data;
    if (data == null) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result =
        await ref.read(territoriesProvider.notifier).importSharedDay(data);
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.importDone(result.added, result.skipped))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final data = _data;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gaps.lg, 0, Gaps.lg, Gaps.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.importSharedTitle, style: text.headlineSmall),
          const SizedBox(height: Gaps.xs),
          Text(l10n.importHint, style: text.bodyMedium),
          const SizedBox(height: Gaps.sm),
          OutlinedButton.icon(
            onPressed: _busy ? null : _paste,
            icon: const Icon(Icons.content_paste_rounded, size: 18),
            label: Text(l10n.pasteMessage),
          ),
          if (_invalid)
            Padding(
              padding: const EdgeInsets.only(top: Gaps.sm),
              child: Text(
                l10n.importInvalid,
                style: text.bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (data != null) ...[
            const SizedBox(height: Gaps.md),
            SectionHeader(DateFormat.yMMMMd(locale).format(data.day)),
            _SharedPreview(data: data),
            const SizedBox(height: Gaps.md),
            FilledButton.icon(
              onPressed: _busy ? null : _import,
              icon: const Icon(Icons.download_rounded),
              label: Text(
                  '${l10n.importAction} · ${l10n.housesCount(data.houseCount)}'),
            ),
          ],
        ],
      ),
    );
  }
}
