import 'package:flutter_test/flutter_test.dart';
import 'package:shelf_stock/product.dart';

void main() {
  test('tax-inclusive price uses cent rounding', () {
    expect(Product.taxInclusivePrice(24.95, 20), 29.94);
    expect(Product.taxInclusivePrice(0.05, 10), 0.06);
  });

  test('database row preserves leading zeroes and nullable stock', () {
    final product = Product(
      barcode: '001234',
      name: 'Coffee',
      category: 'Pantry',
      unitPrice: 24.95,
      taxRate: 20,
    );
    final decoded = Product.fromRow(product.toRow());
    expect(decoded.barcode, '001234');
    expect(decoded.price, 29.94);
    expect(decoded.stock, isNull);
  });
}
