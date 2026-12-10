import '../design/person_avatar.dart';
import '../design/glass.dart';
import '../design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_localizations.dart';
import '../providers/territory_provider.dart';
import '../models/models.dart';
import '../widgets/stats_grid.dart';
import '../widgets/overlap_stack.dart';
import 'street_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class CardTab extends ConsumerStatefulWidget {
  const CardTab({super.key});

  @override
  ConsumerState<CardTab> createState() => _CardTabState();
}

class _CardTabState extends ConsumerState<CardTab> {
  String? _expandedInterestedAddressId;
  String? _expandedBibleStudyAddressId;
  bool _hasInitializedInterested = false;
  bool _hasInitializedBibleStudy = false;

  bool _isRevisitAnchorStatus(VisitStatus status) {
    return status == VisitStatus.interested ||
        status == VisitStatus.returnVisit ||
        status == VisitStatus.bibleStudy;
  }

  bool _isNonInteractionStatus(VisitStatus status) {
    return status == VisitStatus.notHome ||
        status == VisitStatus.notAnswered ||
        status == VisitStatus.emptyHouse;
  }

  bool _isInteractionStatus(VisitStatus status) {
    return status != VisitStatus.unvisited && !_isNonInteractionStatus(status);
  }

  bool _visitHadInteraction(Visit visit) {
    return visit.hadInteraction ?? _isInteractionStatus(visit.status);
  }

  int _completedRevisits(Address address) {
    final visits = [...address.visits]
      ..sort((a, b) => a.date.compareTo(b.date));
    final firstAnchorIndex =
        visits.indexWhere((v) => _isRevisitAnchorStatus(v.status));
    if (firstAnchorIndex == -1) return 0;

    var completed = 0;
    for (int i = firstAnchorIndex + 1; i < visits.length; i++) {
      if (_visitHadInteraction(visits[i])) {
        completed++;
      }
    }
    return completed;
  }

  Visit? _interestAnchorVisit(Address address) {
    if (address.visits.isEmpty) return null;
    final visits = [...address.visits]
      ..sort((a, b) => a.date.compareTo(b.date));
    final anchorIndex =
        visits.indexWhere((v) => _isRevisitAnchorStatus(v.status));
    if (anchorIndex == -1) return null;
    return visits[anchorIndex];
  }

  Visit? _promotedBibleStudyChild(Address address) {
    if (address.visits.isEmpty) return null;

    final visits = [...address.visits]
      ..sort((a, b) => a.date.compareTo(b.date));

    for (int i = visits.length - 1; i >= 0; i--) {
      final child = visits[i];
      if (child.status != VisitStatus.bibleStudy) continue;
      if (child.parentId == null) continue;

      final parentIndex = visits.indexWhere((v) => v.id == child.parentId);
      if (parentIndex == -1) continue;
      final parent = visits[parentIndex];
      if (parent.status != VisitStatus.interested &&
          parent.status != VisitStatus.returnVisit) {
        continue;
      }

      return child;
    }

    return null;
  }

  bool _isPromotedToBibleStudy(Address address) {
    return _promotedBibleStudyChild(address) != null;
  }

  Visit? _lastRelevantVisitForInterested(Address address) {
    if (address.visits.isEmpty) return null;
    final visits = [...address.visits]
      ..sort((a, b) => a.date.compareTo(b.date));

    final anchorIndex =
        visits.indexWhere((v) => _isRevisitAnchorStatus(v.status));
    if (anchorIndex == -1) return address.lastVisit;

    for (int i = visits.length - 1; i >= anchorIndex; i--) {
      if (_visitHadInteraction(visits[i])) return visits[i];
    }

    return visits[anchorIndex];
  }

  String _currentRevisitStageLabel(Address address, AppLocalizations l10n) {
    final completed = _completedRevisits(address);
    if (completed <= 0) return l10n.revisitStage1;
    if (completed == 1) return l10n.revisitStage2;
    return l10n.revisitStageCompleted;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final territoriesAsync = ref.watch(territoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.card),
      ),
      body: territoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text(l10n.errorMessage(e.toString()))),
        data: (territories) {
          // Calcular estatísticas
          int totalVisits = 0;
          int interestedCount = 0;
          int territoriesCount = territories.where((t) => !t.isArchived).length;

          for (var t in territories) {
            if (t.isArchived) continue;
            for (var s in t.streets) {
              for (var a in s.addresses) {
                totalVisits += a.visitCount;
                if (a.currentStatus.index == 4) {
                  interestedCount++;
                }
              }
            }
          }

          final interestedItems = _getInterestedItems(territories, l10n);
          final bibleStudyItems = _getBibleStudyItems(territories, l10n);

          if (!_hasInitializedInterested && interestedItems.isNotEmpty) {
            _hasInitializedInterested = true;
            _expandedInterestedAddressId = interestedItems.first.address.id;
          }

          if (!_hasInitializedBibleStudy && bibleStudyItems.isNotEmpty) {
            _hasInitializedBibleStudy = true;
            _expandedBibleStudyAddressId = bibleStudyItems.first.address.id;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                Gaps.md, Gaps.xs, Gaps.md, Gaps.tabBarClearance),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cards de estatísticas
                StatsGrid(
                  territoriesCount: territoriesCount,
                  interestedCount: interestedCount,
                  visitsCount: totalVisits,
                ),
                const SizedBox(height: 24),

                // Título da seção de interessados
                SectionHeader(l10n.interestedPlural),
                const SizedBox(height: Gaps.xxs),

                // Lista de interessados
                if (interestedItems.isEmpty && bibleStudyItems.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.star_border,
                            size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          l10n.noInterested,
                          style:
                              const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (interestedItems.isNotEmpty)
                    _buildInterestedStack(interestedItems),
                  if (bibleStudyItems.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    // Título da seção de Estudos Bíblicos
                    SectionHeader(l10n.bibleStudiesTitle),
                    const SizedBox(height: Gaps.xxs),
                    _buildBibleStudyStack(bibleStudyItems),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInterestedStack(List<_InterestedItem> items) {
    // O card selecionado vai para a última posição inferior da vertical da pilha
    final List<_InterestedItem> orderedItems;
    final int? activeIndex;

    if (_expandedInterestedAddressId != null &&
        items.any((item) => item.address.id == _expandedInterestedAddressId)) {
      final selectedItem = items.firstWhere(
        (item) => item.address.id == _expandedInterestedAddressId,
      );
      final unselectedItems = items
          .where((item) => item.address.id != _expandedInterestedAddressId)
          .toList();

      orderedItems = [...unselectedItems, selectedItem];
      activeIndex = orderedItems.length - 1; // Última posição inferior
    } else {
      orderedItems = items;
      activeIndex = null;
    }

    return OverlapStack(
      overlap: 12.0,
      activeIndex: activeIndex,
      children: orderedItems.asMap().entries.map<Widget>((entry) {
        final index = entry.key;
        final item = entry.value;
        final isExpanded = index == activeIndex;
        return _InterestedStackCard(
          key: ValueKey(item.address.id),
          item: item,
          isExpanded: isExpanded,
          isBibleStudy: false,
          onHeaderTap: () {
            setState(() {
              _expandedInterestedAddressId =
                  isExpanded ? null : item.address.id;
            });
          },
          onActionTap: () => _openAddress(item),
        );
      }).toList(),
    );
  }

  Widget _buildBibleStudyStack(List<_InterestedItem> items) {
    // O card selecionado vai para a última posição inferior da vertical da pilha
    final List<_InterestedItem> orderedItems;
    final int? activeIndex;

    if (_expandedBibleStudyAddressId != null &&
        items.any((item) => item.address.id == _expandedBibleStudyAddressId)) {
      final selectedItem = items.firstWhere(
        (item) => item.address.id == _expandedBibleStudyAddressId,
      );
      final unselectedItems = items
          .where((item) => item.address.id != _expandedBibleStudyAddressId)
          .toList();

      orderedItems = [...unselectedItems, selectedItem];
      activeIndex = orderedItems.length - 1; // Última posição inferior
    } else {
      orderedItems = items;
      activeIndex = null;
    }

    return OverlapStack(
      overlap: 12.0,
      activeIndex: activeIndex,
      children: orderedItems.asMap().entries.map<Widget>((entry) {
        final index = entry.key;
        final item = entry.value;
        final isExpanded = index == activeIndex;
        return _InterestedStackCard(
          key: ValueKey(item.address.id),
          item: item,
          isExpanded: isExpanded,
          isBibleStudy: true,
          onHeaderTap: () {
            setState(() {
              _expandedBibleStudyAddressId =
                  isExpanded ? null : item.address.id;
            });
          },
          onActionTap: () => _openAddress(item),
        );
      }).toList(),
    );
  }

  void _openAddress(_InterestedItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StreetDetailScreen(
          territoryId: item.territory.id,
          streetId: item.street.id,
          initialAddressId: item.address.id,
        ),
      ),
    );
  }

  List<_InterestedItem> _getInterestedItems(
    List<Territory> territories,
    AppLocalizations l10n,
  ) {
    final items = <_InterestedItem>[];

    for (var t in territories) {
      if (t.isArchived) continue;
      for (var s in t.streets) {
        for (var a in s.addresses) {
          final anchor = _interestAnchorVisit(a);
          if (anchor == null) continue;
          if (anchor.status != VisitStatus.interested &&
              anchor.status != VisitStatus.returnVisit) {
            continue;
          }

          final lastVisit = _lastRelevantVisitForInterested(a) ?? a.lastVisit;
          if (lastVisit == null) continue;

          items.add(_InterestedItem(
            territory: t,
            street: s,
            address: a,
            lastVisit: lastVisit,
            revisitStage: _currentRevisitStageLabel(a, l10n),
          ));
        }
      }
    }

    // Sort by date (most recent first)
    items.sort((a, b) => b.lastVisit.date.compareTo(a.lastVisit.date));
    return items;
  }

  List<_InterestedItem> _getBibleStudyItems(
    List<Territory> territories,
    AppLocalizations l10n,
  ) {
    final items = <_InterestedItem>[];

    for (var t in territories) {
      if (t.isArchived) continue;
      for (var s in t.streets) {
        for (var a in s.addresses) {
          final anchor = _interestAnchorVisit(a);
          if (anchor == null) continue;
          if (anchor.status != VisitStatus.bibleStudy) continue;

          final lastVisit = _lastRelevantVisitForInterested(a) ?? a.lastVisit;
          if (lastVisit == null) continue;

          items.add(_InterestedItem(
            territory: t,
            street: s,
            address: a,
            lastVisit: lastVisit,
            revisitStage: _currentRevisitStageLabel(a, l10n),
          ));
        }
      }
    }

    // Sort by date (most recent first)
    items.sort((a, b) => b.lastVisit.date.compareTo(a.lastVisit.date));
    return items;
  }
}

class _InterestedStackCard extends ConsumerWidget {
  final _InterestedItem item;
  final bool isExpanded;
  final bool isBibleStudy;
  final VoidCallback onHeaderTap;
  final VoidCallback onActionTap;

  const _InterestedStackCard({
    super.key,
    required this.item,
    required this.isExpanded,
    required this.isBibleStudy,
    required this.onHeaderTap,
    required this.onActionTap,
  });

  Color _getUrgencyColor(int days) {
    if (days > 14) return const Color(0xFFFF453A);
    if (days > 7) return const Color(0xFFFF9F0A);
    return const Color(0xFF34C759);
  }

  String _resolvePersonName(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (item.lastVisit.personName?.isNotEmpty == true) {
      return item.lastVisit.personName!;
    }
    if (item.lastVisit.parentId != null) {
      try {
        final parent = item.address.visits
            .firstWhere((v) => v.id == item.lastVisit.parentId);
        if (parent.personName?.isNotEmpty == true) {
          return parent.personName!;
        }
      } catch (_) {}
    }
    try {
      return item.address.visits
          .firstWhere((v) => v.personName?.isNotEmpty == true)
          .personName!;
    } catch (_) {}

    return l10n.noName;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final days = DateTime.now().difference(item.lastVisit.date).inDays;
    final personName = _resolvePersonName(context);

    // Herdar metadados (categoria e gênero) do pai ou de outros registros no endereço
    final personCategory = item.lastVisit.personCategory ??
        () {
          if (item.lastVisit.parentId != null) {
            try {
              return item.address.visits
                  .firstWhere((v) => v.id == item.lastVisit.parentId)
                  .personCategory;
            } catch (_) {}
          }
          try {
            return item.address.visits
                .firstWhere((v) => v.personCategory != null)
                .personCategory;
          } catch (_) {}
          return null;
        }();

    final gender = item.lastVisit.gender ??
        () {
          if (item.lastVisit.parentId != null) {
            try {
              return item.address.visits
                  .firstWhere((v) => v.id == item.lastVisit.parentId)
                  .gender;
            } catch (_) {}
          }
          try {
            return item.address.visits
                .firstWhere((v) => v.gender != null)
                .gender;
          } catch (_) {}
          return null;
        }();

    final catIconPath = personCategory?.getIconPath(gender);

    final cs = theme.colorScheme;
    final text = theme.textTheme;
    final g = context.glass;
    final accentColor = isBibleStudy ? const Color(0xFFAF52DE) : cs.primary;
    final urgency = _getUrgencyColor(days);
    // Superfície opaca: os cartões se sobrepõem na pilha.
    final cardBg = Color.alphaBlend(
        g.fill,
        theme.scaffoldBackgroundColor == Colors.transparent
            ? (isDark ? const Color(0xFF09090B) : const Color(0xFFF2F2F7))
            : theme.scaffoldBackgroundColor);
    final address =
        '${item.street.name}, ${item.address.number}${item.territory.neighborhood?.isNotEmpty == true ? ' - ${item.territory.neighborhood}' : ''}';

    return AnimatedContainer(
      duration: Motion.medium,
      curve: Motion.spring,
      decoration: ShapeDecoration(
        color: cardBg,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
          side: BorderSide(
            color: isExpanded ? accentColor.withValues(alpha: 0.55) : g.border,
            width: isExpanded ? 1.4 : 1,
          ),
        ),
        shadows: [
          BoxShadow(
            color: g.shadow
                .withValues(alpha: g.shadow.a * (isExpanded ? 1.8 : 0.9)),
            blurRadius: isExpanded ? 28 : 12,
            offset: Offset(0, isExpanded ? 10 : 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Cabeçalho (nome) — toque assume a sobreposição
          Pressable(
            onTap: onHeaderTap,
            scale: 0.985,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gaps.lg, 14, Gaps.md, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      personName,
                      style: text.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!isExpanded)
                    StatusPill(
                      label: l10n.daysCount(days),
                      color: urgency,
                      icon: Icon(Icons.schedule_rounded,
                          size: 12, color: urgency),
                    ),
                ],
              ),
            ),
          ),

          Divider(height: 1, color: cs.outlineVariant),

          // Espaço de sobreposição quando recolhido
          if (!isExpanded) const SizedBox(height: 12),

          // 2. Corpo (apenas quando expandido)
          if (isExpanded)
            GestureDetector(
              onTap: onActionTap,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    Gaps.lg, Gaps.lg, Gaps.md, Gaps.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _PersonAvatar(
                          iconPath: catIconPath,
                          color: accentColor,
                          isBibleStudy: isBibleStudy,
                        ),
                        const SizedBox(width: Gaps.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.daysCount(days),
                                style: text.displaySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: tabularFigures,
                                  color: urgency == const Color(0xFFFF453A)
                                      ? urgency
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  StatusPill(
                                      label: item.revisitStage,
                                      color: accentColor),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gaps.md),

                    // Endereço
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.place_rounded, size: 18, color: accentColor),
                        const SizedBox(width: 6),
                        Expanded(child: Text(address, style: text.titleSmall)),
                      ],
                    ),

                    // Notas
                    if (item.lastVisit.notes?.isNotEmpty == true) ...[
                      const SizedBox(height: Gaps.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Gaps.sm),
                        decoration: ShapeDecoration(
                          color: cs.onSurface.withValues(alpha: 0.05),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(
                                Radii.inner(Radii.xl, Gaps.xs)),
                          ),
                        ),
                        child: Text(
                          item.lastVisit.notes!,
                          style: text.bodyMedium?.copyWith(
                              color: cs.onSurface.withValues(alpha: 0.85)),
                        ),
                      ),
                    ],

                    const SizedBox(height: Gaps.md),

                    // Ações
                    Row(
                      children: [
                        _CardAction(
                          icon: Icons.map_rounded,
                          tooltip: l10n.openMaps,
                          onTap: () => launchUrl(Uri.parse(
                            'https://www.google.com/maps/search/?api=1&query='
                            '${Uri.encodeComponent('${item.street.name}, ${item.address.number}')}',
                          )),
                        ),
                        const SizedBox(width: Gaps.xs),
                        _CardAction(
                          icon: Icons.navigation_rounded,
                          tooltip: l10n.navigate,
                          onTap: () => launchUrl(Uri.parse(
                            'https://www.google.com/maps/dir/?api=1&destination='
                            '${Uri.encodeComponent('${item.street.name}, ${item.address.number}')}',
                          )),
                        ),
                        const Spacer(),
                        Pressable(
                          onTap: onActionTap,
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: ShapeDecoration(
                              color: accentColor,
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(Radii.md),
                              ),
                              shadows: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_rounded,
                                    color: _onColor(accentColor), size: 22),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.visitLabel,
                                  style: text.labelLarge
                                      ?.copyWith(color: _onColor(accentColor)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Color _onColor(Color c) =>
      ThemeData.estimateBrightnessForColor(c) == Brightness.dark
          ? Colors.white
          : const Color(0xFF111114);
}

/// Avatar com o bonequinho da pessoa em anel com gradiente.
class _PersonAvatar extends StatelessWidget {
  const _PersonAvatar({
    required this.iconPath,
    required this.color,
    required this.isBibleStudy,
  });

  final String? iconPath;
  final Color color;
  final bool isBibleStudy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, color.withValues(alpha: 0.35)],
            ),
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: ClipOval(
            child: ColoredBox(
              color: cs.surfaceContainerHighest,
              child: iconPath != null
                  ? Image.asset(
                      iconPath!,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) =>
                          const PersonAvatar(size: 62),
                    )
                  : const PersonAvatar(size: 62),
            ),
          ),
        ),
        if (isBibleStudy)
          Positioned(
            bottom: -2,
            right: -2,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFFFF9F0A),
                shape: BoxShape.circle,
                border: Border.all(color: cs.surface, width: 2),
              ),
              child: const Center(
                  child: Text('📖', style: TextStyle(fontSize: 11))),
            ),
          ),
      ],
    );
  }
}

/// Botão tonal squircle do cartão.
class _CardAction extends StatelessWidget {
  const _CardAction(
      {required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        scale: 0.92,
        child: Container(
          width: 48,
          height: 48,
          decoration: ShapeDecoration(
            color: cs.onSurface.withValues(alpha: 0.06),
            shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(Radii.md)),
          ),
          child:
              Icon(icon, color: cs.onSurface.withValues(alpha: 0.8), size: 22),
        ),
      ),
    );
  }
}

class _InterestedItem {
  final Territory territory;
  final Street street;
  final Address address;
  final Visit lastVisit;
  final String revisitStage;

  _InterestedItem({
    required this.territory,
    required this.street,
    required this.address,
    required this.lastVisit,
    required this.revisitStage,
  });
}
