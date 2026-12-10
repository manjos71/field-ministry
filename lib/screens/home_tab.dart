import '../design/glass.dart';
import '../design/tokens.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/service_timer_provider.dart';
import '../providers/publisher_profile_provider.dart';
import '../providers/theme_provider.dart';
import '../models/publisher_profile.dart';
import '../widgets/service_planning_calendar.dart';
import '../providers/territory_provider.dart';
import '../config/app_localizations.dart';
import 'monthly_history_screen.dart';

class HomeTab extends ConsumerStatefulWidget {
  const HomeTab({super.key});

  @override
  ConsumerState<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<HomeTab> {
  final TextEditingController _nameController = TextEditingController();
  String _userName = 'Publicador';
  String? _userImagePath;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final db = await ref.read(databaseServiceProvider.future);
    final name = db.getSetting<String>('user_name');
    final imagePath = db.getSetting<String>('user_image_path');

    if (mounted) {
      setState(() {
        if (name != null) {
          _userName = name;
          _nameController.text = name;
        }
        _userImagePath = imagePath;
      });
    }
  }

  Future<void> _saveUserName(String name) async {
    if (name.trim().isEmpty) return;
    final db = await ref.read(databaseServiceProvider.future);
    await db.saveSetting('user_name', name.trim());
    setState(() {
      _userName = name.trim();
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final persistedPath = await _persistProfileImage(pickedFile.path);
      final db = await ref.read(databaseServiceProvider.future);
      await db.saveSetting('user_image_path', persistedPath);
      setState(() {
        _userImagePath = persistedPath;
      });
    }
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      final persistedPath = await _persistProfileImage(pickedFile.path);
      final db = await ref.read(databaseServiceProvider.future);
      await db.saveSetting('user_image_path', persistedPath);
      setState(() {
        _userImagePath = persistedPath;
      });
    }
  }

  Future<String> _persistProfileImage(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return sourcePath;

    final documentsDir = await getApplicationDocumentsDirectory();
    final profileDir = Directory('${documentsDir.path}/profile_images');
    if (!await profileDir.exists()) {
      await profileDir.create(recursive: true);
    }

    final extension = _extractExtension(sourcePath);
    final targetPath =
        '${profileDir.path}/profile_${DateTime.now().millisecondsSinceEpoch}$extension';
    final copied = await sourceFile.copy(targetPath);
    return copied.path;
  }

  String _extractExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == path.length - 1) {
      return '.jpg';
    }

    final extension = path.substring(dotIndex);
    if (extension.length > 6) return '.jpg';
    return extension;
  }

  void _showImageOptions(BuildContext context, AppLocalizations l10n) {
    showGlassSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(l10n.chooseFromGallery),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(l10n.takePhoto),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            if (_userImagePath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(l10n.removePhoto,
                    style: const TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  final db = await ref.read(databaseServiceProvider.future);
                  await db.saveSetting('user_image_path', null);
                  setState(() {
                    _userImagePath = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(File(_userImagePath!)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Usar a cor selecionada diretamente para evitar que o tema escuro a ofusque
    final selectedColor = ref.watch(themeColorProvider);

    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final today = DateFormat(
            "EEEE, d 'de' MMMM", locale.startsWith('pt') ? 'pt_BR' : null)
        .format(DateTime.now());
    final todayLabel = locale.startsWith('pt')
        ? today[0].toUpperCase() + today.substring(1)
        : DateFormat.MMMMEEEEd(locale).format(DateTime.now());

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              Gaps.screen, Gaps.md, Gaps.screen, Gaps.tabBarClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabeçalho com título grande (toque abre o perfil)
              Pressable(
                onTap: () => _showProfileSheet(context),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            todayLabel,
                            style: text.labelMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${l10n.welcome}, $_userName',
                            style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(l10n.goodWorkInMinistry, style: text.bodyMedium),
                        ],
                      ),
                    ),
                    const SizedBox(width: Gaps.md),
                    GestureDetector(
                      onTap: () {
                        if (_userImagePath != null && !kIsWeb) {
                          _showFullScreenImage(context);
                        } else {
                          _showProfileSheet(context);
                        }
                      },
                      onLongPress: () {
                        if (kIsWeb) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.photoEditUnavailable)),
                          );
                          return;
                        }
                        _showImageOptions(context, l10n);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              selectedColor,
                              selectedColor.withValues(alpha: 0.35)
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: selectedColor.withValues(alpha: 0.35),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: cs.surface,
                          backgroundImage: _userImagePath != null
                              ? (kIsWeb
                                  ? NetworkImage(_userImagePath!)
                                  : FileImage(File(_userImagePath!))
                                      as ImageProvider)
                              : null,
                          child: _userImagePath == null
                              ? Icon(Icons.add_a_photo_outlined,
                                  size: 24, color: cs.onSurfaceVariant)
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Gaps.xl),
              // Monthly Time Display with Progress Indicator
              const SizedBox(height: 8),
              const _MonthlyTimeDisplay(),

              // Calendário de Planejamento
              SectionHeader(l10n.monthlyPlanning),
              const ServicePlanningCalendar(),
            ],
          ),
        ),
      ),
    );
  }

  void _showProfileSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showGlassSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ProfileBottomSheet(
        userName: _userName,
        onSaveName: (name) {
          _saveUserName(name);
          setState(() => _userName = name);
        },
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    _nameController.text = _userName;
    showGlassDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.yourName),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.enterYourName),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              _saveUserName(_nameController.text);
              Navigator.pop(context);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}

// ── Monthly Time Display ──────────────────────────────────────────────────────

/// Anel de progresso animado com mola.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress, required this.color});

  final double? progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const size = 84.0;
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress ?? 0),
        duration: Motion.slow,
        curve: Motion.springGentle,
        builder: (context, v, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: progress == null ? 0 : v,
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: cs.onSurface.withValues(alpha: 0.08),
            ),
            Center(
              child: progress == null
                  ? Icon(Icons.timer_outlined, color: color, size: 30)
                  : Text(
                      '${(v * 100).round()}%',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFeatures: tabularFigures,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bloco pequeno do grid bento.
class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  final Widget icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassCard(
      radius: Radii.lg,
      padding: const EdgeInsets.fromLTRB(Gaps.md, Gaps.sm, Gaps.sm, Gaps.sm),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(height: Gaps.xs),
          Text(
            value,
            style: text.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: tabularFigures,
            ),
          ),
          Text(label,
              style: text.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _MonthlyTimeDisplay extends ConsumerStatefulWidget {
  const _MonthlyTimeDisplay();

  @override
  ConsumerState<_MonthlyTimeDisplay> createState() =>
      _MonthlyTimeDisplayState();
}

class _MonthlyTimeDisplayState extends ConsumerState<_MonthlyTimeDisplay> {
  MonthlyServiceTime? _data;
  DateTime? _loadedMonth;

  @override
  void initState() {
    super.initState();
    final selected = ref.read(selectedCalendarMonthProvider);
    print(
        '🔵 _MonthlyTimeDisplay.initState: mês selecionado = ${selected.month}/${selected.year}');
    _loadedMonth = selected;
    _loadForMonth(selected);

    // 🔧 CORREÇÃO: Mover listener do build() para initState()
    // Isso garante que dispare corretamente quando o mês muda
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listen<DateTime>(selectedCalendarMonthProvider, (prev, next) {
        print(
            '🟠 Listener disparou! Antes: ${prev?.month}/${prev?.year}, Depois: ${next.month}/${next.year}');
        if (prev?.year != next.year || prev?.month != next.month) {
          print('📍 Mudança de mês detectada! Carregando novo mês...');
          if (mounted) {
            setState(() {
              _data = null; // limpa dados do mês anterior na hora
              _loadedMonth = next;
            });
            _loadForMonth(next);
          }
        }
      });
    });
  }

  Future<void> _loadForMonth(DateTime month) async {
    final stats = await ref
        .read(monthlyServiceTimeProvider.notifier)
        .getStatsForSpecificMonth(month.year, month.month);
    // Só atualiza se ainda é o mês que foi pedido
    if (mounted &&
        _loadedMonth?.year == month.year &&
        _loadedMonth?.month == month.month) {
      setState(() => _data = stats);
    }
    // Sincroniza o provider para que updateManualStats salve no mês certo
    if (mounted) {
      await ref
          .read(monthlyServiceTimeProvider.notifier)
          .loadMonth(month.year, month.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final colorScheme = Theme.of(context).colorScheme;

    final selected = ref.watch(selectedCalendarMonthProvider);
    // Reage quando dados forem salvos via updateManualStats
    final providerData = ref.watch(monthlyServiceTimeProvider);

    final MonthlyServiceTime data;
    if (providerData.year == selected.year &&
        providerData.month == selected.month) {
      data = providerData;
    } else {
      data = _data ??
          MonthlyServiceTime(year: selected.year, month: selected.month);
    }

    final profile = ref.watch(publisherProfileProvider);
    final progressStatus = ref.watch(progressStatusProvider);
    final now = DateTime.now();
    final isCurrentMonth =
        selected.year == now.year && selected.month == now.month;
    final bool hasTarget = isCurrentMonth && profile.effectiveTargetHours > 0;
    final bool isOnTrack = progressStatus.isOnTrack;
    final String statusEmoji = !hasTarget ? '' : (isOnTrack ? '😊' : '😟');

    Future<void> editStats() async {
      final h = data.totalMinutes ~/ 60;
      final m = data.totalMinutes % 60;
      final timeController = TextEditingController(
        text: data.totalMinutes > 0
            ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}'
            : '',
      );
      final revisitController = TextEditingController(
        text: data.revisitCount > 0 ? '${data.revisitCount}' : '',
      );
      final studyController = TextEditingController(
        text: data.bibleStudyCount > 0 ? '${data.bibleStudyCount}' : '',
      );

      await showGlassDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            l10n.monthlyTimeTitle(
              l10n.getMonthName(selected.month),
              selected.year,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: timeController,
                keyboardType: TextInputType.datetime,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.hoursAndMinutes,
                  hintText: l10n.exampleTime,
                  suffixText: l10n.timeFormatHhMm,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.timer),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: revisitController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.revisits,
                  hintText: l10n.exampleNumber,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.loop),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: studyController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.bibleStudies,
                  hintText: l10n.exampleNumber,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.menu_book),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final text = timeController.text
                    .trim()
                    .replaceAll(',', ':')
                    .replaceAll('.', ':');
                int? totalMinutes;
                if (text.contains(':')) {
                  final parts = text.split(':');
                  final hh = int.tryParse(parts[0]) ?? 0;
                  final mm =
                      parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
                  totalMinutes = hh * 60 + mm;
                } else if (text.isNotEmpty) {
                  final hours = double.tryParse(text);
                  if (hours != null) totalMinutes = (hours * 60).round();
                }
                final revisits = int.tryParse(revisitController.text.trim());
                final studies = int.tryParse(studyController.text.trim());
                Navigator.pop(ctx);
                // Garante que o provider está no mês correto antes de salvar
                await ref
                    .read(monthlyServiceTimeProvider.notifier)
                    .loadMonth(selected.year, selected.month);
                await ref
                    .read(monthlyServiceTimeProvider.notifier)
                    .updateManualStats(
                      minutes: totalMinutes,
                      revisits: revisits,
                      bibleStudies: studies,
                    );
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      );
    }

    final cs = colorScheme;
    final text = Theme.of(context).textTheme;
    const onTrackColor = Color(0xFF34C759);
    const behindColor = Color(0xFFFF9F0A);
    final accent =
        !hasTarget ? cs.primary : (isOnTrack ? onTrackColor : behindColor);
    final target = profile.effectiveTargetHours.toDouble();
    final doneHours = data.totalMinutes / 60.0;
    final double? progress =
        target > 0 ? (doneHours / target).clamp(0.0, 1.0).toDouble() : null;
    final monthLabel =
        '${l10n.getMonthName(selected.month).substring(0, 3)} ${selected.year}';

    void openHistory() {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => MonthlyHistoryScreen(
          year: selected.year,
          month: selected.month,
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cartão principal (bento grande)
        GlassCard(
          tint: hasTarget ? accent : null,
          padding:
              const EdgeInsets.fromLTRB(Gaps.lg, Gaps.md, Gaps.md, Gaps.lg),
          onTap: editStats,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.monthlyTime,
                      style:
                          text.titleSmall?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (hasTarget) ...[
                    StatusPill(
                      label: isOnTrack ? l10n.onTrack : l10n.behind,
                      color: accent,
                      icon: Text(statusEmoji,
                          style: const TextStyle(fontSize: 11)),
                    ),
                    const SizedBox(width: Gaps.xs),
                  ],
                  StatusPill(label: monthLabel, color: cs.primary),
                ],
              ),
              const SizedBox(height: Gaps.md),
              Row(
                children: [
                  _ProgressRing(progress: progress, color: accent),
                  const SizedBox(width: Gaps.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              AnimatedSwitcher(
                                duration: Motion.medium,
                                switchInCurve: Motion.spring,
                                transitionBuilder: (c, a) => FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(
                                      begin: const Offset(0, 0.25),
                                      end: Offset.zero,
                                    ).animate(a),
                                    child: c,
                                  ),
                                ),
                                child: Text(
                                  data.formattedTime,
                                  key: ValueKey(data.formattedTime),
                                  style: text.displayMedium?.copyWith(
                                    fontFeatures: tabularFigures,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.edit_rounded,
                                  size: 16, color: cs.onSurfaceVariant),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasTarget
                              ? '${l10n.target}: ${profile.effectiveTargetHours}h  ·  ${l10n.expected}: ${progressStatus.expectedHours.toStringAsFixed(1)}h'
                              : (target > 0
                                  ? '${l10n.target}: ${profile.effectiveTargetHours}h'
                                  : monthLabel),
                          style: text.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Gaps.sm),
        // Blocos menores (bento)
        Row(
          children: [
            Expanded(
              child: _BentoTile(
                icon: const Icon(Icons.loop_rounded,
                    color: Color(0xFFFF9F0A), size: 20),
                value: '${data.revisitCount}',
                label: l10n.revisits,
                onTap: editStats,
              ),
            ),
            const SizedBox(width: Gaps.sm),
            Expanded(
              child: _BentoTile(
                icon: const Icon(Icons.menu_book_rounded,
                    color: Color(0xFFAF52DE), size: 20),
                value: '${data.bibleStudyCount}',
                label: l10n.bibleStudies,
                onTap: editStats,
              ),
            ),
            const SizedBox(width: Gaps.sm),
            Expanded(
              child: _BentoTile(
                icon: Icon(Icons.history_rounded, color: cs.primary, size: 20),
                value: hasTarget
                    ? '${progressStatus.remainingHours.toStringAsFixed(progressStatus.remainingHours % 1 == 0 ? 0 : 1)}h'
                    : '—',
                label:
                    hasTarget ? l10n.historyRemainingLabel : l10n.historyLabel,
                onTap: openHistory,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Profile bottom sheet ──────────────────────────────────────────────────────

class _ProfileBottomSheet extends ConsumerStatefulWidget {
  final String userName;
  final void Function(String) onSaveName;

  const _ProfileBottomSheet({required this.userName, required this.onSaveName});

  @override
  ConsumerState<_ProfileBottomSheet> createState() =>
      _ProfileBottomSheetState();
}

class _ProfileBottomSheetState extends ConsumerState<_ProfileBottomSheet> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.userName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _typeName(PublisherType t, AppLocalizations l10n) {
    switch (t) {
      case PublisherType.publisher:
        return l10n.publisherTypeName;
      case PublisherType.auxiliaryPioneer:
        return l10n.auxiliaryPioneerTypeName;
      case PublisherType.regularPioneer:
        return l10n.regularPioneerTypeName;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(publisherProfileProvider);
    final notifier = ref.read(publisherProfileProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Name
            Text(l10n.yourName,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: l10n.enterYourName,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final name = _nameCtrl.text.trim();
                    if (name.isNotEmpty) {
                      widget.onSaveName(name);
                      Navigator.pop(context);
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),

            // Tipo de Publicador
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person),
              title: Text(l10n.publisherType),
              subtitle: Text(_typeName(profile.type, l10n)),
              trailing: DropdownButton<PublisherType>(
                value: profile.type,
                underline: const SizedBox(),
                items: [
                  DropdownMenuItem(
                      value: PublisherType.publisher,
                      child: Text(l10n.publisher)),
                  DropdownMenuItem(
                      value: PublisherType.auxiliaryPioneer,
                      child: Text(l10n.auxiliaryPioneer)),
                  DropdownMenuItem(
                      value: PublisherType.regularPioneer,
                      child: Text(l10n.regularPioneer)),
                ],
                onChanged: (t) {
                  if (t != null) notifier.setType(t);
                },
              ),
            ),

            const Divider(),

            // Meta de horas (depende do tipo)
            if (profile.type == PublisherType.publisher)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.hourGoal),
                subtitle: Text(
                    '${profile.customTargetHours ?? 0} ${l10n.hoursPerMonth}'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showHoursDialog(
                    context,
                    l10n,
                    initial: (profile.customTargetHours ?? 0).toString(),
                    onSave: (h) => notifier.setCustomTargetHours(h),
                  ),
                ),
              ),

            if (profile.type == PublisherType.auxiliaryPioneer)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.hourGoal),
                subtitle:
                    Text('${profile.monthlyTargetHours} ${l10n.hoursPerMonth}'),
                trailing: DropdownButton<AuxiliaryPioneerTarget>(
                  value:
                      profile.auxiliaryTarget ?? AuxiliaryPioneerTarget.hours15,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(
                        value: AuxiliaryPioneerTarget.hours15,
                        child: Text('15 ${l10n.hours}')),
                    DropdownMenuItem(
                        value: AuxiliaryPioneerTarget.hours30,
                        child: Text('30 ${l10n.hours}')),
                  ],
                  onChanged: (t) {
                    if (t != null) notifier.setAuxiliaryTarget(t);
                  },
                ),
              ),

            if (profile.type == PublisherType.regularPioneer) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.hourGoal),
                subtitle: Text('50 ${l10n.hoursPerMonth}'),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '50h',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.volunteer_activism),
                title: Text(l10n.creditHours),
                subtitle: Text(
                  '${profile.creditHours} ${l10n.volunteerWorkHours}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: Colors.green),
                      tooltip: l10n.addCreditHours,
                      onPressed: profile.creditHours > 0
                          ? () {
                              ref
                                  .read(monthlyServiceTimeProvider.notifier)
                                  .addTime(
                                      Duration(hours: profile.creditHours));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n
                                      .creditHoursAdded(profile.creditHours)),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () =>
                          _showCreditDialog(context, l10n, profile, notifier),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCreditDialog(
    BuildContext context,
    AppLocalizations l10n,
    PublisherProfile profile,
    PublisherProfileNotifier notifier,
  ) {
    final ctrl = TextEditingController(text: profile.creditHours.toString());
    showGlassDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.creditHours),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.volunteerWorkHoursDescription,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.creditHoursLabel,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              notifier.setCreditHours(int.tryParse(ctrl.text) ?? 0);
              Navigator.pop(ctx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _showHoursDialog(
    BuildContext context,
    AppLocalizations l10n, {
    required String initial,
    required void Function(int) onSave,
  }) {
    final ctrl = TextEditingController(text: initial);
    showGlassDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.hourGoal),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
              labelText: l10n.hoursPerMonth,
              border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              onSave(int.tryParse(ctrl.text) ?? 0);
              Navigator.pop(ctx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
