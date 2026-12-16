import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/core/utils/json_read.dart';
import 'package:trydos/features/home/data/models/get_orders_model.dart';
import 'package:trydos/features/home/data/models/convert_item_from_cart_to_oldCart_model.dart';

/// Test ledger · wave 01 Core runtime · unit "Order json types".
///
/// A field read straight out of json carries an implicit cast, and the cast is
/// only correct while the server keeps sending that exact type. When it does
/// not, the throw happens inside `fromJson` — so the whole response is lost,
/// not the one field. The orders list goes empty because a single number
/// turned decimal on the server.
///
/// It has happened twice: `Variation.qty`, then `GetOrderVariationModel.qty`
/// (`type 'double' is not a subtype of type 'int?'`). Neither showed up until
/// a device hit it.
///
/// So these tests do not check a value, they check **tolerance**: every field
/// the server could send as a number or as text must parse either way, and a
/// value that cannot be read must leave its own field null without taking the
/// response down with it.
void main() {
  group('the readers', () {
    test('an int field accepts every shape a number arrives in', () {
      expect(jsonInt(2), 2);
      expect(jsonInt(2.0), 2, reason: 'this is the crash that was reported');
      expect(jsonInt(2.7), 2);
      expect(jsonInt('2'), 2);
      expect(jsonInt('2.0'), 2, reason: 'int.tryParse alone returns null here');
      expect(jsonInt(' 2 '), 2);
    });

    test('a double field accepts the same shapes', () {
      expect(jsonDouble(2), 2.0);
      expect(jsonDouble(2.5), 2.5);
      expect(jsonDouble('2.5'), 2.5);
      expect(jsonDouble('2'), 2.0);
    });

    test('a text field accepts a number', () {
      // The same crash in the other direction: a String field handed an int.
      expect(jsonText(7), '7');
      expect(jsonText(7.5), '7.5');
      expect(jsonText('seven'), 'seven');
    });

    test('what cannot be read is null, never a throw', () {
      expect(jsonInt(null), isNull);
      expect(jsonInt('abc'), isNull);
      expect(jsonInt(''), isNull);
      expect(jsonDouble(null), isNull);
      expect(jsonDouble('abc'), isNull);
      expect(jsonText(null), isNull);
      expect(jsonText(''), isNull, reason: 'an empty field reads as absent');
    });
  });

  group('the variation the crash came from', () {
    /// The payload shape, with [qty] free to be whatever the server sends.
    Map<String, dynamic> payload(dynamic qty) => <String, dynamic>{
      'id': '12',
      'size': 'M',
      'type': 'size',
      'price': 100,
      'offer_price': 90.5,
      'luck_price': '80',
      'sku': 'SKU-1',
      'qty': qty,
    };

    test('qty parses whether it is sent as int, double or text', () {
      for (final dynamic sent in <dynamic>[2, 2.0, '2', '2.0']) {
        final GetOrderVariationModel v = GetOrderVariationModel.fromJson(
          payload(sent),
        );
        expect(v.qty, 2, reason: 'qty sent as ${sent.runtimeType}: $sent');
      }
    });

    test('a missing or unreadable qty leaves the rest of the model intact', () {
      for (final dynamic sent in <dynamic>[null, 'abc']) {
        final GetOrderVariationModel v = GetOrderVariationModel.fromJson(
          payload(sent),
        );
        expect(v.qty, isNull);
        // The point: the other fields still arrived.
        expect(v.sku, 'SKU-1');
        expect(v.price, 100.0);
      }
    });

    test('the prices parse from int, double and text alike', () {
      final GetOrderVariationModel v = GetOrderVariationModel.fromJson(
        payload(1),
      );
      expect(v.price, 100.0);
      expect(v.offerPrice, 90.5);
      expect(v.luckPrice, 80.0);
    });

    test('an id sent as a number does not bring the parse down', () {
      // `id` is declared String but the server may send 12 rather than "12".
      final Map<String, dynamic> json = payload(1)..['id'] = 12;
      final GetOrderVariationModel v = GetOrderVariationModel.fromJson(json);
      expect(v.id, '12');
    });
  });

  group('the detail row that holds the variation', () {
    test('a whole row parses with decimals everywhere a count is expected', () {
      // This is the parse that failed on the device: the row builds the
      // variation list, so one bad number inside took the row with it.
      final Map<String, dynamic> row = <String, dynamic>{
        'id': 5,
        'order_id': 9,
        'product_id': 77,
        'product_slug': 'a-product',
        'qty': 3.0,
        'is_stock_decreased': 1.0,
        'is_odoo_product': 0.0,
        'odoo_id': 42.0,
        'variation': <Map<String, dynamic>>[
          <String, dynamic>{'id': '1', 'qty': 2.0, 'sku': 'S'},
        ],
      };

      late OrderListDetailModel detail;
      expect(
        () => detail = OrderListDetailModel.fromJson(row),
        returnsNormally,
      );
      expect(detail.id, 5);
      expect(detail.isStockDecreased, 1);
      expect(detail.odooId, 42);
      expect(detail.variation?.single.qty, 2);
    });
  });

  group('a successful reply whose data is an empty list', () {
    test('parses instead of throwing', () {
      // The server sends `data: {...}` when there is content and `data: []`
      // when there is not. `Map.from` on that empty list threw on a reply that
      // had already succeeded (200, isSuccessful: true), so a cart that was
      // converted read as a failure.
      late ConvertItemFromCartToOldCartModel m;
      expect(
        () => m = ConvertItemFromCartToOldCartModel.fromJson(<String, dynamic>{
          'isSuccessful': true,
          'hasContent': false,
          'code': 200,
          'message': 'done',
          'detailed_error': null,
          'data': <dynamic>[],
        }),
        returnsNormally,
      );
      expect(m.isSuccessful, isTrue);
      expect(m.data, isNull, reason: 'no content is no data');
    });

    test('a real map still arrives', () {
      final ConvertItemFromCartToOldCartModel m =
          ConvertItemFromCartToOldCartModel.fromJson(<String, dynamic>{
            'isSuccessful': true,
            'hasContent': true,
            'data': <String, dynamic>{'moved': 3},
          });
      expect(m.data, <String, dynamic>{'moved': 3});
    });
  });
}
