import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frontend/core/app.dart';

void main() {
  testWidgets('app boots', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PortalCiotApp()));
    expect(find.text('Portal CIOT TAC Agregado'), findsOneWidget);
  });
}
