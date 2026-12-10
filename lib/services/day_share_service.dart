import 'dart:convert';
import 'dart:io' show gzip;

import '../models/models.dart';

/// Compartilhamento das casas trabalhadas num dia com um companheiro.
///
/// Privacidade (LGPD): o pacote leva só o que é preciso para o companheiro
/// saber quais casas já foram trabalhadas — território, rua, número e um
/// resultado genérico da visita. Nunca saem do aparelho: nome, telefone,
/// anotações, gênero, faixa etária, tom de pele, fotos e observações do
/// território. Casas de interessados (com interessado, revisita ou estudo
/// em qualquer data) ou com dados pessoais anotados ficam totalmente de fora.
/// Outros resultados que possam revelar a religião do morador (dado
/// sensível, art. 5º, II) vão apenas como "Atendeu".
class DayShareService {
  static const prefix = 'FMSHARE1:';
  static final _codeRegex = RegExp(r'FMSHARE1:([A-Za-z0-9_\-=]+)');

  /// Resultados que podem ser compartilhados como estão.
  static const shareableStatuses = {
    VisitStatus.notHome,
    VisitStatus.notAtHome,
    VisitStatus.notAnswered,
    VisitStatus.noTime,
    VisitStatus.emptyHouse,
    VisitStatus.answered,
    VisitStatus.letterLeft,
  };

  /// Converte o resultado real no resultado que pode sair do aparelho.
  static VisitStatus sanitizeStatus(VisitStatus status) =>
      shareableStatuses.contains(status) ? status : VisitStatus.answered;

  /// Resultados que marcam a casa como de um interessado.
  static const interestedStatuses = {
    VisitStatus.interested,
    VisitStatus.returnVisit,
    VisitStatus.bibleStudy,
  };

  static bool _hasPersonalData(Visit v) =>
      (v.personName?.trim().isNotEmpty ?? false) ||
      (v.phoneNumber?.trim().isNotEmpty ?? false) ||
      (v.notes?.trim().isNotEmpty ?? false) ||
      v.parentId != null;

  /// Casa que não pode sair do aparelho: é de um interessado ou tem dados
  /// pessoais anotados em alguma visita.
  static bool isPrivateAddress(Address a) => a.visits.any(
      (v) => interestedStatuses.contains(v.status) || _hasPersonalData(v));

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Monta o pacote do dia. Uma entrada por casa (a última visita do dia).
  /// [territoryIds] limita aos territórios escolhidos (null = todos).
  static SharedDay build(List<Territory> territories, DateTime day,
      {Set<String>? territoryIds}) {
    final result = <SharedTerritory>[];
    for (final t in territories) {
      if (territoryIds != null && !territoryIds.contains(t.id)) continue;
      final streets = <SharedStreet>[];
      for (final s in t.streets) {
        final houses = <SharedHouse>[];
        for (final a in s.addresses) {
          final ofDay = a.visits
              .where((v) =>
                  _sameDay(v.date, day) && v.status != VisitStatus.unvisited)
              .toList()
            ..sort((x, y) => x.date.compareTo(y.date));
          if (ofDay.isEmpty) continue;
          if (isPrivateAddress(a)) continue;
          final last = ofDay.last;
          houses.add(SharedHouse(
            number: a.number,
            status: sanitizeStatus(last.status),
            key: last.id,
          ));
        }
        if (houses.isNotEmpty) {
          streets.add(SharedStreet(name: s.name, houses: houses));
        }
      }
      if (streets.isNotEmpty) {
        result.add(SharedTerritory(
          id: t.id,
          name: t.name,
          neighborhood: t.neighborhood,
          streets: streets,
        ));
      }
    }
    return SharedDay(day: DateTime(day.year, day.month, day.day), territories: result);
  }

  /// Codifica o pacote num texto curto para enviar por mensagem.
  static String encode(SharedDay data) {
    final json = jsonEncode(data.toJson());
    final bytes = gzip.encode(utf8.encode(json));
    return '$prefix${base64Url.encode(bytes)}';
  }

  /// Procura e decodifica um pacote dentro de um texto (ex.: mensagem colada).
  static SharedDay? decode(String text) {
    final match = _codeRegex.firstMatch(text.replaceAll(RegExp(r'\s'), ''));
    if (match == null) return null;
    try {
      final bytes = gzip.decode(base64Url.decode(match.group(1)!));
      final map = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (map['v'] != 1) return null;
      return SharedDay.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  static String _norm(String? s) =>
      (s ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Junta o pacote recebido aos territórios locais. Cria território, rua ou
  /// casa que não existir. Importar a mesma mensagem duas vezes não duplica.
  /// Devolve os territórios alterados e quantas casas foram adicionadas.
  static MergeResult merge(
    List<Territory> local,
    SharedDay data, {
    required String Function() newId,
  }) {
    final changed = <String, Territory>{};
    var added = 0;
    var skipped = 0;
    final date = DateTime(data.day.year, data.day.month, data.day.day, 12);

    for (final st in data.territories) {
      Territory? t = local.cast<Territory?>().firstWhere(
            (x) => _norm(x!.name) == _norm(st.name),
            orElse: () => null,
          );
      if (t == null) {
        t = Territory(
          id: newId(),
          name: st.name,
          neighborhood: st.neighborhood,
          createdAt: DateTime.now(),
        );
        local.add(t);
      }

      for (final ss in st.streets) {
        Street? s = t.streets.cast<Street?>().firstWhere(
              (x) => _norm(x!.name) == _norm(ss.name),
              orElse: () => null,
            );
        if (s == null) {
          s = Street(id: newId(), name: ss.name, createdAt: DateTime.now());
          t.streets.add(s);
        }

        for (final h in ss.houses) {
          Address? a = s.addresses.cast<Address?>().firstWhere(
                (x) => _norm(x!.number) == _norm(h.number),
                orElse: () => null,
              );
          if (a == null) {
            a = Address(id: newId(), number: h.number, createdAt: DateTime.now());
            s.addAddress(a);
          }
          // Nunca mistura com casas de interessados do próprio aparelho.
          if (isPrivateAddress(a)) {
            skipped++;
            continue;
          }
          final visitId = 'shared_${h.key}';
          if (a.visits.any((v) => v.id == visitId || v.id == h.key)) {
            skipped++;
            continue;
          }
          a.addVisit(Visit(
            id: visitId,
            date: date,
            status: sanitizeStatus(h.status),
          ));
          a.visits.sort((x, y) => x.date.compareTo(y.date));
          added++;
          changed[t.id] = t;
        }
      }
    }
    return MergeResult(
        territories: changed.values.toList(), added: added, skipped: skipped);
  }
}

class MergeResult {
  final List<Territory> territories;
  final int added;
  final int skipped;
  MergeResult(
      {required this.territories, required this.added, required this.skipped});
}

class SharedDay {
  final DateTime day;
  final List<SharedTerritory> territories;
  SharedDay({required this.day, required this.territories});

  int get houseCount => territories.fold(0, (n, t) => n + t.houseCount);

  Map<String, dynamic> toJson() => {
        'v': 1,
        'd': DayShareService._dayKey(day),
        't': territories.map((t) => t.toJson()).toList(),
      };

  factory SharedDay.fromJson(Map<String, dynamic> j) => SharedDay(
        day: DateTime.parse(j['d'] as String),
        territories: (j['t'] as List)
            .map((e) => SharedTerritory.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SharedTerritory {
  /// Só usado localmente (seleção na tela); não vai no pacote.
  final String? id;
  final String name;
  final String? neighborhood;
  final List<SharedStreet> streets;
  SharedTerritory(
      {this.id, required this.name, this.neighborhood, required this.streets});

  int get houseCount => streets.fold(0, (n, s) => n + s.houses.length);

  Map<String, dynamic> toJson() => {
        'n': name,
        if (neighborhood != null && neighborhood!.isNotEmpty) 'b': neighborhood,
        's': streets.map((s) => s.toJson()).toList(),
      };

  factory SharedTerritory.fromJson(Map<String, dynamic> j) => SharedTerritory(
        name: j['n'] as String,
        neighborhood: j['b'] as String?,
        streets: (j['s'] as List)
            .map((e) => SharedStreet.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SharedStreet {
  final String name;
  final List<SharedHouse> houses;
  SharedStreet({required this.name, required this.houses});

  Map<String, dynamic> toJson() => {
        'n': name,
        'h': houses.map((h) => h.toJson()).toList(),
      };

  factory SharedStreet.fromJson(Map<String, dynamic> j) => SharedStreet(
        name: j['n'] as String,
        houses: (j['h'] as List)
            .map((e) => SharedHouse.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SharedHouse {
  final String number;
  final VisitStatus status;

  /// Identificador aleatório da visita (UUID), usado só para não importar
  /// duas vezes. Não identifica pessoas.
  final String key;
  SharedHouse({required this.number, required this.status, required this.key});

  Map<String, dynamic> toJson() => {
        'n': number,
        's': status.name,
        'k': key,
      };

  factory SharedHouse.fromJson(Map<String, dynamic> j) {
    final status = VisitStatus.values.firstWhere(
      (s) => s.name == j['s'],
      orElse: () => VisitStatus.answered,
    );
    return SharedHouse(
      number: j['n'] as String,
      status: DayShareService.sanitizeStatus(status),
      key: j['k'] as String,
    );
  }
}
