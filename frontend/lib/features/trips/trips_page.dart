import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/platform_actions.dart';
import '../../core/widgets.dart';

final tripsProvider = FutureProvider<List<dynamic>>(
  (ref) async =>
      (await ref.watch(dioProvider).get('/trips')).data as List<dynamic>,
);

class TripsPage extends ConsumerStatefulWidget {
  const TripsPage({super.key});

  @override
  ConsumerState<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends ConsumerState<TripsPage> {
  final tacId = TextEditingController();
  final driverName = TextEditingController(text: 'TAC Agregado Demo');
  final driverCpf = TextEditingController(text: '98765432101');
  final driverRntrc = TextEditingController(text: '98765433');
  final plate = TextEditingController(text: 'ABC1D23');
  final trailerPlate = TextEditingController(text: 'XYZ9A88');
  final axles = TextEditingController(text: '6');
  final origin = TextEditingController(text: 'Sao Paulo/SP');
  final destination = TextEditingController(text: 'Campinas/SP');
  final originCep = TextEditingController(text: '01001000');
  final destinationCep = TextEditingController(text: '13010000');
  final km = TextEditingController(text: '98');
  final freight = TextEditingController(text: '1850');
  final tollValue = TextEditingController(text: '120');
  final fuelAdvance = TextEditingController(text: '600');
  final taxDiscount = TextEditingController(text: '0');
  final additionalValue = TextEditingController(text: '0');
  final documentNumber = TextEditingController(
    text: 'NF-e 35260700000190000123550010000012341000012345',
  );
  final invoiceNumber = TextEditingController(text: '12345');
  final invoiceSeries = TextEditingController(text: '1');
  final invoiceValue = TextEditingController(text: '2250');
  final paymentMethod = TextEditingController(text: 'Cartao Pamcard');
  final paymentType = TextEditingController(text: 'A vista - parcela unica');
  final paymentDueDate = TextEditingController();
  final installments = TextEditingController(text: '1');
  final bankCode = TextEditingController(text: '001');
  final agency = TextEditingController(text: '1234');
  final accountNumber = TextEditingController(text: '12345-6');
  final accountType = TextEditingController(text: 'Conta Corrente');
  final pixType = TextEditingController(text: 'CPF');
  final pixKey = TextEditingController(text: '98765432101');
  final notes = TextEditingController(
    text: 'Contrato TAC Agregado 10 a 30 dias',
  );
  late final TextEditingController startDate;
  late final TextEditingController expectedEndDate;
  bool issuing = false;

  @override
  void initState() {
    super.initState();
    startDate = TextEditingController(
      text: DateTime.now().subtract(const Duration(days: 15)).toIso8601String(),
    );
    expectedEndDate = TextEditingController(
      text: DateTime.now().toIso8601String(),
    );
    paymentDueDate.text = DateTime.now().toIso8601String();
  }

  String operationalNotes() {
    return [
      notes.text,
      '',
      'Dados do TAC',
      'Motorista: ${driverName.text}',
      'CPF: ${driverCpf.text}',
      'RNTRC: ${driverRntrc.text}',
      '',
      'Documentos fiscais',
      'Chave/documento: ${documentNumber.text}',
      'Nota fiscal: ${invoiceNumber.text}',
      'Serie: ${invoiceSeries.text}',
      'Valor da nota: ${invoiceValue.text}',
      '',
      'Valores do frete',
      'Frete contratado: ${freight.text}',
      'Vale pedagio: ${tollValue.text}',
      'Adiantamento combustivel: ${fuelAdvance.text}',
      'Desconto imposto/tarifa: ${taxDiscount.text}',
      'Acrescimo: ${additionalValue.text}',
      '',
      'Pagamento',
      'Meio: ${paymentMethod.text}',
      'Tipo: ${paymentType.text}',
      'Vencimento parcela: ${paymentDueDate.text}',
      'Parcelas: ${installments.text}',
      '',
      'Conta bancaria / PIX',
      'Banco: ${bankCode.text}',
      'Agencia: ${agency.text}',
      'Conta: ${accountNumber.text}',
      'Tipo conta: ${accountType.text}',
      'PIX: ${pixType.text} - ${pixKey.text}',
    ].join('\n');
  }

  Future<void> emitNewCiot() async {
    setState(() => issuing = true);
    try {
      final trip = await ref
          .read(dioProvider)
          .post(
            '/trips',
            data: {
              'tac_id': tacId.text.isEmpty ? 'demo-tac' : tacId.text,
              'plate': plate.text,
              'trailer_plate': trailerPlate.text,
              'axles': int.tryParse(axles.text) ?? 0,
              'origin': origin.text,
              'destination': destination.text,
              'origin_cep': originCep.text,
              'destination_cep': destinationCep.text,
              'distance_km': double.tryParse(km.text) ?? 0,
              'freight_value': double.tryParse(freight.text) ?? 0,
              'start_date': startDate.text,
              'expected_end_date': expectedEndDate.text,
              'payment_method': paymentMethod.text,
              'notes': operationalNotes(),
            },
          );
      final tripId = trip.data['id'].toString();
      final ciot = await ref
          .read(dioProvider)
          .post('/ciots/emit', data: {'trip_id': tripId});
      ref.invalidate(tripsProvider);
      if (!mounted) return;
      previewIssuedCiot(Map<String, dynamic>.from(ciot.data as Map));
    } catch (e) {
      showError(e);
    } finally {
      if (mounted) setState(() => issuing = false);
    }
  }

  void previewIssuedCiot(Map item) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('CIOT emitido: ${item['number']}'),
        content: SelectableText(ciotSummary(item, details: operationalNotes())),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              printCiot(item, details: operationalNotes());
            },
            icon: const Icon(Icons.print_outlined),
            label: const Text('Imprimir'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.check),
            label: const Text('Concluir'),
          ),
        ],
      ),
    );
  }

  void printCiot(Map item, {String? details}) {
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
  <pre>${ciotSummary(item, details: details)}</pre>
  <script>window.print();</script>
</body>
</html>
''';
    openPrintPage(htmlContent);
  }

  void sendCiot(Map item) {
    final subject = Uri.encodeComponent('CIOT ${item['number']}');
    final body = Uri.encodeComponent(
      ciotSummary(item, details: operationalNotes()),
    );
    openMail(subject, body);
  }

  String ciotSummary(Map item, {String? details}) {
    return [
      'CIOT: ${item['number']}',
      'Status: ${item['status']}',
      'Protocolo: ${item['protocol']}',
      'Mensagem: ${item['message'] ?? ''}',
      'ID interno: ${item['id']}',
      'Contrato/viagem: ${item['trip_id']}',
      if (details != null && details.trim().isNotEmpty) ...['', details],
      '',
      'Ambiente: demonstracao com Roadcard/Pamcard em sandbox.',
    ].join('\n');
  }

  void showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString()),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Emitir novo CIOT',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xff0a1c3e), Color(0xff1b3f8a)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_outlined, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Emissao de CIOT TAC Agregado com validacao de periodo operacional entre 10 e 30 dias.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _CiotForm(
            children: [
              _SectionTitle(icon: Icons.badge_outlined, title: 'TAC agregado'),
              _Field(
                width: 260,
                controller: tacId,
                label: 'TAC cadastrado ou ID',
              ),
              _Field(width: 260, controller: driverName, label: 'Nome do TAC'),
              _Field(width: 170, controller: driverCpf, label: 'CPF do TAC'),
              _Field(width: 150, controller: driverRntrc, label: 'RNTRC'),
              _SectionTitle(
                icon: Icons.local_shipping_outlined,
                title: 'Veiculo',
              ),
              _Field(width: 150, controller: plate, label: 'Cavalo'),
              _Field(width: 160, controller: trailerPlate, label: 'Implemento'),
              _Field(width: 120, controller: axles, label: 'Eixos'),
              _SectionTitle(icon: Icons.route_outlined, title: 'Rota'),
              _Field(width: 210, controller: origin, label: 'Cidade origem'),
              _Field(width: 150, controller: originCep, label: 'CEP origem'),
              _Field(
                width: 210,
                controller: destination,
                label: 'Cidade destino',
              ),
              _Field(
                width: 150,
                controller: destinationCep,
                label: 'CEP destino',
              ),
              _Field(width: 120, controller: km, label: 'KM'),
              _SectionTitle(
                icon: Icons.receipt_long_outlined,
                title: 'Documentos fiscais',
              ),
              _Field(
                width: 360,
                controller: documentNumber,
                label: 'Chave/documento fiscal',
              ),
              _Field(width: 150, controller: invoiceNumber, label: 'Nota'),
              _Field(width: 120, controller: invoiceSeries, label: 'Serie'),
              _Field(width: 150, controller: invoiceValue, label: 'Valor nota'),
              _SectionTitle(
                icon: Icons.event_available_outlined,
                title: 'Contrato',
              ),
              _Field(width: 250, controller: startDate, label: 'Data inicio'),
              _Field(
                width: 250,
                controller: expectedEndDate,
                label: 'Final prevista',
              ),
              _SectionTitle(
                icon: Icons.payments_outlined,
                title: 'Valores do frete',
              ),
              _Field(width: 150, controller: freight, label: 'Frete'),
              _Field(width: 150, controller: tollValue, label: 'Vale pedagio'),
              _Field(
                width: 190,
                controller: fuelAdvance,
                label: 'Adiant. combustivel',
              ),
              _Field(
                width: 170,
                controller: taxDiscount,
                label: 'Desconto/tarifa',
              ),
              _Field(
                width: 150,
                controller: additionalValue,
                label: 'Acrescimo',
              ),
              _SectionTitle(icon: Icons.credit_card, title: 'Pagamento'),
              _Field(width: 190, controller: paymentMethod, label: 'Meio'),
              _Field(width: 230, controller: paymentType, label: 'Tipo'),
              _Field(
                width: 230,
                controller: paymentDueDate,
                label: 'Vencimento',
              ),
              _Field(width: 120, controller: installments, label: 'Parcelas'),
              _SectionTitle(
                icon: Icons.account_balance_outlined,
                title: 'Conta bancaria / PIX',
              ),
              _Field(width: 110, controller: bankCode, label: 'Banco'),
              _Field(width: 130, controller: agency, label: 'Agencia'),
              _Field(width: 160, controller: accountNumber, label: 'Conta'),
              _Field(width: 180, controller: accountType, label: 'Tipo conta'),
              _Field(width: 130, controller: pixType, label: 'Tipo PIX'),
              _Field(width: 220, controller: pixKey, label: 'Chave PIX'),
              _SectionTitle(icon: Icons.notes_outlined, title: 'Observacoes'),
              _Field(width: 320, controller: notes, label: 'Observacoes'),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(190, 54),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onPressed: issuing ? null : emitNewCiot,
                icon: const Icon(Icons.assignment_turned_in_outlined),
                label: Text(issuing ? 'Emitindo...' : 'Emitir CIOT'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CiotForm extends StatelessWidget {
  const _CiotForm({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          runSpacing: 14,
          spacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xffeef4fb),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffdbe7f6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xff1b3f8a)),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xff1a2b4a),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.width,
    required this.controller,
    required this.label,
  });
  final double width;
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
