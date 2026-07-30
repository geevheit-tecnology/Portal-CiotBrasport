import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/platform_actions.dart';
import '../../core/widgets.dart';

final ciotsProvider = FutureProvider<List<dynamic>>(
  (ref) async =>
      (await ref.watch(dioProvider).get('/ciots')).data as List<dynamic>,
);

final historyTripsProvider = FutureProvider<List<dynamic>>(
  (ref) async =>
      (await ref.watch(dioProvider).get('/trips')).data as List<dynamic>,
);

class CiotHistoryPage extends ConsumerWidget {
  const CiotHistoryPage({super.key});

  Future<void> close(BuildContext context, WidgetRef ref, String id) async {
    try {
      await ref.read(dioProvider).post('/ciots/$id/close');
      ref.invalidate(ciotsProvider);
      ref.invalidate(historyTripsProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void previewCiot(BuildContext context, Map item, Map? trip) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('CIOT ${item['number']}'),
        content: SelectableText(ciotSummary(item, trip: trip)),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              printCiot(item, trip: trip);
            },
            icon: const Icon(Icons.print_outlined),
            label: const Text('Imprimir'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              sendCiot(item, trip: trip);
            },
            icon: const Icon(Icons.mail_outline),
            label: const Text('Enviar'),
          ),
        ],
      ),
    );
  }

  void printCiot(Map item, {Map? trip}) {
    final htmlContent =
        '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <title>CIOT ${item['number']}</title>
  <style>
    body { font-family: Arial, sans-serif; margin: 32px; color: #111827; }
    h1 { font-size: 24px; margin-bottom: 4px; }
    .badge { display: inline-block; padding: 6px 10px; border: 1px solid #111827; border-radius: 4px; margin: 12px 0; }
    pre { white-space: pre-wrap; font-size: 14px; line-height: 1.5; }
  </style>
</head>
<body>
  <h1>Portal CIOT TAC Agregado</h1>
  <div class="badge">${item['status']}</div>
  <pre>${ciotSummary(item, trip: trip)}</pre>
  <script>window.print();</script>
</body>
</html>
''';
    openPrintPage(htmlContent);
  }

  void sendCiot(Map item, {Map? trip}) {
    final subject = Uri.encodeComponent('CIOT ${item['number']}');
    final body = Uri.encodeComponent(ciotSummary(item, trip: trip));
    openMail(subject, body);
  }

  String ciotSummary(Map item, {Map? trip}) {
    return [
      'CIOT: ${item['number']}',
      'Status: ${item['status']}',
      'Protocolo: ${item['protocol']}',
      'Mensagem: ${item['message'] ?? ''}',
      'ID interno: ${item['id']}',
      'Contrato/viagem: ${item['trip_id']}',
      if (trip != null) ...[
        '',
        'Rota: ${trip['origin']} -> ${trip['destination']}',
        'Veiculo: ${trip['plate']} / ${trip['trailer_plate']}',
        'Frete: ${trip['freight_value']}',
        'Pagamento: ${trip['payment_method']}',
        if ((trip['notes'] ?? '').toString().trim().isNotEmpty) ...[
          '',
          trip['notes'].toString(),
        ],
      ],
      '',
      'Ambiente: demonstracao com Roadcard/Pamcard em sandbox.',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ciots = ref.watch(ciotsProvider);
    final trips = ref.watch(historyTripsProvider);
    return PageFrame(
      title: 'Historico de CIOT',
      action: IconButton(
        tooltip: 'Atualizar',
        onPressed: () => ref.invalidate(ciotsProvider),
        icon: const Icon(Icons.refresh),
      ),
      child: ciots.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Erro: $e'),
        data: (rows) => trips.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Erro: $e'),
          data: (tripRows) {
            final tripById = {
              for (final trip in tripRows)
                (trip as Map)['id'].toString(): Map<String, dynamic>.from(trip),
            };

            return Card(
              elevation: 0,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final item = rows[i] as Map;
                  final trip = tripById[item['trip_id'].toString()];
                  return ListTile(
                    leading: const Icon(Icons.assignment_turned_in_outlined),
                    title: Text('${item['number']}'),
                    subtitle: Text(
                      trip == null
                          ? 'Protocolo ${item['protocol']}'
                          : '${trip['origin']} -> ${trip['destination']} | Protocolo ${item['protocol']}',
                    ),
                    isThreeLine: false,
                    trailing: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Chip(
                          label: Text(item['status'].toString()),
                          backgroundColor: item['status'] == 'ENCERRADO'
                              ? const Color(0xffdff5ea)
                              : const Color(0xfffff3d7),
                          side: BorderSide.none,
                        ),
                        IconButton(
                          tooltip: 'Visualizar',
                          onPressed: () => previewCiot(context, item, trip),
                          icon: const Icon(Icons.visibility_outlined),
                        ),
                        IconButton(
                          tooltip: 'Imprimir',
                          onPressed: () => printCiot(item, trip: trip),
                          icon: const Icon(Icons.print_outlined),
                        ),
                        IconButton(
                          tooltip: 'Enviar',
                          onPressed: () => sendCiot(item, trip: trip),
                          icon: const Icon(Icons.mail_outline),
                        ),
                        if (item['status'] != 'ENCERRADO')
                          OutlinedButton.icon(
                            onPressed: () =>
                                close(context, ref, item['id'].toString()),
                            icon: const Icon(Icons.check),
                            label: const Text('Encerrar'),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
