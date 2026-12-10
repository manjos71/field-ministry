import 'dart:convert';
import 'dart:io' show gzip;

import 'package:field_ministry/models/models.dart';
import 'package:field_ministry/services/day_share_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 10, 10, 30);

  Territory sample() {
    Address addr(String n, List<Visit> visits) =>
        Address(id: 'a$n', number: n, createdAt: today, visits: visits);
    return Territory(
      id: 't1',
      name: 'Território 5',
      neighborhood: 'Centro',
      notes: 'nota privada do território',
      imagePath: '/foto.jpg',
      createdAt: today,
      streets: [
        Street(id: 's1', name: 'Rua A', createdAt: today, addresses: [
          addr('10', [Visit(id: 'v10', date: today, status: VisitStatus.notHome)]),
          addr('12', [Visit(id: 'v12', date: today, status: VisitStatus.answered)]),
          // Interessado: com nome e telefone — nunca pode sair.
          addr('14', [
            Visit(
              id: 'v14',
              date: today,
              status: VisitStatus.interested,
              personName: 'Maria Silva',
              phoneNumber: '11999998888',
              notes: 'gosta de salmos',
              gender: Gender.female,
            ),
          ]),
          // Já foi interessado antes; hoje ninguém em casa — também fica fora.
          addr('16', [
            Visit(
                id: 'v16a',
                date: today.subtract(const Duration(days: 20)),
                status: VisitStatus.interested),
            Visit(id: 'v16b', date: today, status: VisitStatus.notHome),
          ]),
          // Anotação pessoal em visita comum — fica fora.
          addr('18', [
            Visit(
                id: 'v18',
                date: today,
                status: VisitStatus.answered,
                notes: 'senhor de cadeira de rodas'),
          ]),
          // Testemunha: vai só como "Atendeu".
          addr('20', [Visit(id: 'v20', date: today, status: VisitStatus.witness)]),
          // Outro dia — não entra.
          addr('22', [
            Visit(
                id: 'v22',
                date: today.subtract(const Duration(days: 1)),
                status: VisitStatus.notHome),
          ]),
        ]),
      ],
    );
  }

  test('pacote só tem casas permitidas e nenhum dado pessoal', () {
    final data = DayShareService.build([sample()], today);
    final houses = data.territories.single.streets.single.houses;
    expect(houses.map((h) => h.number), ['10', '12', '20']);
    expect(houses.last.status, VisitStatus.answered);

    final code = DayShareService.encode(data);
    final raw = utf8.decode(gzip.decode(
        base64Url.decode(code.substring(DayShareService.prefix.length))));
    for (final secret in [
      'Maria',
      '1199999',
      'salmos',
      'cadeira',
      'nota privada',
      'foto',
      'interested',
      'witness',
      'gender',
      'v14',
      'v16',
      'v18',
    ]) {
      expect(raw.contains(secret), isFalse, reason: 'vazou "$secret"');
    }
  });

  test('importação junta ao território local sem duplicar', () {
    final code = DayShareService.encode(DayShareService.build([sample()], today));
    final received = DayShareService.decode('Mensagem do WhatsApp:\n$code\n');
    expect(received, isNotNull);

    var n = 0;
    final local = [
      Territory(id: 'x', name: ' território 5 ', createdAt: today),
    ];
    final first =
        DayShareService.merge(local, received!, newId: () => 'id${n++}');
    expect(first.added, 3);
    expect(local.length, 1);
    final street = local.single.streets.single;
    expect(street.addresses.map((a) => a.number), ['10', '12', '20']);

    final again =
        DayShareService.merge(local, received, newId: () => 'id${n++}');
    expect(again.added, 0);
    expect(again.skipped, 3);
  });

  test('texto sem código é rejeitado', () {
    expect(DayShareService.decode('oi, tudo bem?'), isNull);
    expect(DayShareService.decode('FMSHARE1:lixo'), isNull);
  });
}
