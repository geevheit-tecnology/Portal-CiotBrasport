import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/widgets.dart';

final tacsProvider = FutureProvider<List<dynamic>>((ref) async {
  final res = await ref.watch(dioProvider).get('/tacs');
  return res.data as List<dynamic>;
});

class TacPage extends ConsumerStatefulWidget {
  const TacPage({super.key});

  @override
  ConsumerState<TacPage> createState() => _TacPageState();
}

class _TacPageState extends ConsumerState<TacPage> {
  final name = TextEditingController(text: 'Motorista TAC Demo');
  final cpf = TextEditingController(text: '12345678909');
  final rntrc = TextEditingController(text: '12345678');

  Future<void> save() async {
    await ref
        .read(dioProvider)
        .post(
          '/tacs',
          data: {
            'name': name.text,
            'cpf': cpf.text,
            'rntrc': rntrc.text,
            'phone': '(11) 99999-0000',
            'email': 'tac@demo.local',
            'cep': '01001000',
            'address': 'Praca da Se',
            'city': 'Sao Paulo',
            'uf': 'SP',
            'ibge': '3550308',
          },
        );
    ref.invalidate(tacsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(tacsProvider);
    return PageFrame(
      title: 'Cadastro TAC',
      child: Column(
        children: [
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                runSpacing: 12,
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Nome'),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: TextField(
                      controller: cpf,
                      decoration: const InputDecoration(labelText: 'CPF'),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: rntrc,
                      decoration: const InputDecoration(labelText: 'RNTRC'),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Salvar TAC'),
                  ),
                ],
              ),
            ),
          ),
          items.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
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
                    leading: const Icon(Icons.badge_outlined),
                    title: Text(item['name'] ?? ''),
                    subtitle: Text(
                      'CPF ${item['cpf']} - RNTRC ${item['rntrc']}',
                    ),
                    trailing: Text(item['status'] ?? ''),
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
