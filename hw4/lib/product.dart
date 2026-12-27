class Product {
  Product({
    required this.barcode,
    required this.name,
    required this.category,
    required this.unitPrice,
    required this.taxRate,
    this.stock,
  }) : price = taxInclusivePrice(unitPrice, taxRate);

  Product.fromRow(Map<String, Object?> row)
    : barcode = row['BarcodeNo'] as String,
      name = row['ProductName'] as String,
      category = row['Category'] as String,
      unitPrice = (row['UnitPrice'] as num).toDouble(),
      taxRate = row['TaxRate'] as int,
      price = (row['Price'] as num).toDouble(),
      stock = row['StockInfo'] as int?;

  static double taxInclusivePrice(double unitPrice, int taxRate) {
    final unitCents = (unitPrice * 100).round();
    final totalCents = (unitCents * (100 + taxRate) + 50) ~/ 100;
    return totalCents / 100;
  }

  final String barcode;
  final String name;
  final String category;
  final double unitPrice;
  final int taxRate;
  final double price;
  final int? stock;

  Map<String, Object?> toRow() => {
    'BarcodeNo': barcode,
    'ProductName': name,
    'Category': category,
    'UnitPrice': unitPrice,
    'TaxRate': taxRate,
    'Price': price,
    'StockInfo': stock,
  };
}
