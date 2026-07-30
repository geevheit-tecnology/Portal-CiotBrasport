import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/widgets.dart';

final dashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ref.watch(dioProvider).get('/dashboard');
  return Map<String, dynamic>.from(res.data as Map);
});

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider);
    return PageFrame(
      title: 'Dashboard operacional',
      action: Wrap(
        spacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () => context.go('/trips'),
            icon: const Icon(Icons.assignment_add),
            label: const Text('Novo CIOT'),
          ),
          OutlinedButton.icon(
            onPressed: () => context.go('/ciots'),
            icon: const Icon(Icons.manage_search_outlined),
            label: const Text('Historico'),
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(dashboardProvider),
          ),
        ],
      ),
      child: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Erro: $e'),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth > 900
                    ? 4
                    : constraints.maxWidth > 560
                    ? 2
                    : 1;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    MetricCard(
                      label: 'CIOT emitidos',
                      value: '${d['issued']}',
                      icon: Icons.assignment_turned_in,
                    ),
                    MetricCard(
                      label: 'CIOT ativos',
                      value: '${d['active']}',
                      icon: Icons.local_shipping,
                    ),
                    MetricCard(
                      label: 'Encerrados',
                      value: '${d['closed']}',
                      icon: Icons.check_circle_outline,
                    ),
                    MetricCard(
                      label: 'Erros integração',
                      value: '${d['integration_errors']}',
                      icon: Icons.warning_amber,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ambiente de validação',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final alert in (d['alerts'] as List))
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(alert.toString()),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
