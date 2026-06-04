import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wasteless/screens/customer/customer_green_header_card.dart';

void main() {
  testWidgets('CustomerGreenHeader does not overflow with title and subtitle',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustomerGreenHeader.withDate(
              title: 'Hello, Yamama Adem!',
              date: DateTime(2020, 5, 28),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomerGreenHeader does not overflow with leading avatar',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustomerGreenHeader(
              title: 'Yamama Adem',
              subtitle: 'yamama@example.com',
              leading: Container(
                width: 52,
                height: 52,
                color: Colors.white24,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
