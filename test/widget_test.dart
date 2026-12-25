import 'package:flutter_test/flutter_test.dart';
import 'package:prism_contacts/main.dart';

void main() {
  testWidgets('PrismContactsApp renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const PrismContactsApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Manage Your'), findsOneWidget);
    expect(find.text('Contact Circle'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
  });
}
