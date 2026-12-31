import 'package:flutter_test/flutter_test.dart';
import 'package:datbike_quantum_charger/main.dart';
import 'package:datbike_quantum_charger/state/app_controller.dart';

void main() {
  testWidgets('App renders main navigation tabs', (WidgetTester tester) async {
    final controller = AppController();
    controller.isLoading = false;

    await tester.pumpWidget(QuantumChargeApp(controller: controller));

    expect(find.text('Sạc pin'), findsOneWidget);
    expect(find.text('Thống kê'), findsOneWidget);
    expect(find.text('Cài đặt'), findsOneWidget);
  });
}
