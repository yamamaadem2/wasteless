import 'package:flutter_test/flutter_test.dart';
import 'package:wasteless/models/order.dart';

AppOrder _order({
  required String status,
  String fulfillmentMethod = 'pickup',
  bool appSaleRecorded = false,
}) {
  return AppOrder(
    id: 'o1',
    customerId: 'c1',
    items: const [],
    fulfillmentMethod: fulfillmentMethod,
    paymentMethod: 'cash',
    subtotal: 0,
    deliveryFee: 0,
    total: 0,
    status: status,
    appSaleRecorded: appSaleRecorded,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('countsTowardAppSold', () {
    test('pending, accepted, ready_for_pickup are not sold', () {
      for (final status in ['pending', 'accepted', 'ready_for_pickup']) {
        expect(_order(status: status).countsTowardAppSold, isFalse);
        expect(
          _order(status: status, fulfillmentMethod: 'delivery')
              .countsTowardAppSold,
          isFalse,
        );
      }
    });

    test('completed is sold for pickup and delivery', () {
      expect(_order(status: 'completed').countsTowardAppSold, isTrue);
      expect(
        _order(status: 'completed', fulfillmentMethod: 'delivery')
            .countsTowardAppSold,
        isTrue,
      );
    });

    test('appSaleRecorded alone does not count as sold', () {
      expect(
        _order(status: 'ready_for_pickup', appSaleRecorded: true)
            .countsTowardAppSold,
        isFalse,
      );
      expect(
        _order(status: 'accepted', appSaleRecorded: true)
            .countsTowardAppSold,
        isFalse,
      );
    });
  });

  group('shouldRecordAppSaleForTransition', () {
    test('only records on transition to completed', () {
      final ready = _order(status: 'ready_for_pickup');
      expect(ready.shouldRecordAppSaleForTransition('completed'), isTrue);
      expect(ready.shouldRecordAppSaleForTransition('accepted'), isFalse);

      final acceptedDelivery =
          _order(status: 'accepted', fulfillmentMethod: 'delivery');
      expect(
        acceptedDelivery.shouldRecordAppSaleForTransition('ready_for_pickup'),
        isFalse,
      );
      expect(
        acceptedDelivery.shouldRecordAppSaleForTransition('completed'),
        isTrue,
      );
    });
  });
}
