import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/widgets.dart';

final integrationLogsProvider = FutureProvider<List<dynamic>>(
  (ref) async =>
      (await ref.watch(dioProvider).get('/logs/integration')).data
          as List<dynamic>,
);
final auditLogsProvider = FutureProvider<List<dynamic>>(
  (ref) async =>
      (await ref.watch(dioProvider).get('/logs/audit')).data as List<dynamic>,
);

class LogsPage extends ConsumerWidget {
  const LogsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final integrations = ref.watch(integrationLogsProvider);
    final audits = ref.watch(auditLogsProvider);
    return PageFrame(
      title: 'Logs e auditoria',
      action: IconButton(
        icon: const Icon(Icons.refresh),
        onPressed: () {
          ref.invalidate(integrationLogsProvider);
          ref.invalidate(auditLogsProvider);
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Integrações Roadcard',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          integrations.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Erro: $e'),
            data: (rows) => Card(
              elevation: 0,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final item = rows[i] as Map;
                  return ListTile(
                    leading: const Icon(Icons.http),
                    title: Text('${item['endpoint']} - HTTP ${item['status']}'),
                    subtitle: Text(
                      '${item['duration_ms']} ms - ${item['response']}',
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Auditoria',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          audits.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Erro: $e'),
            data: (rows) => Card(
              elevation: 0,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final item = rows[i] as Map;
                  return ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(item['action'] ?? ''),
                    subtitle: Text('${item['user']} - ${item['message']}'),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
