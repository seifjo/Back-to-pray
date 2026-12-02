import 'package:flutter_test/flutter_test.dart';
import 'package:tilawi_asr_prototype/main.dart';

void main() {
  testWidgets('prototype exposes model loading and recording controls', (
    tester,
  ) async {
    await tester.pumpWidget(const PrototypeApp());

    expect(find.text('Tilawi ASR Phase B'), findsOneWidget);
    expect(find.text('Load model'), findsOneWidget);
    expect(find.text('Start recording'), findsOneWidget);
  });
}
