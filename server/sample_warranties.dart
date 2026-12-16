/// Example products for the first run of the server.
///
/// Purchase dates are counted back from today, so there is always one
/// warranty that is ending soon and one that has expired.
List<Map<String, dynamic>> createSampleWarranties(DateTime today) {
  String purchaseDate({required int monthsAgo, int daysLater = 0}) {
    // Day 28 at most, because every month has one.
    final dayOfMonth = today.day > 28 ? 28 : today.day;
    final date = DateTime.utc(
      today.year,
      today.month - monthsAgo,
      dayOfMonth + daysLater,
    );
    return date.toIso8601String().split('T').first;
  }

  return [
    {
      'id': 1,
      'productName': 'Front-load washing machine',
      'brandName': 'LG',
      'category': 'appliances',
      'storeName': 'eXtra',
      'purchaseDate': purchaseDate(monthsAgo: 10),
      'warrantyMonths': 24,
      'purchasePrice': 2199,
      'serialNumber': 'WM-408-22913',
      'receiptNote': 'Paper receipt in the kitchen drawer.',
    },
    {
      'id': 2,
      'productName': 'Noise-cancelling headphones',
      'brandName': 'Sony',
      'category': 'electronics',
      'storeName': 'Jarir Bookstore',
      'purchaseDate': purchaseDate(monthsAgo: 12, daysLater: 18),
      'warrantyMonths': 12,
      'purchasePrice': 1299,
      'serialNumber': 'WH-5521087',
      'receiptNote': 'Left ear cup clicks. Take it in before the cover ends.',
    },
    {
      'id': 3,
      'productName': 'Cordless drill',
      'brandName': 'Bosch',
      'category': 'tools',
      'storeName': 'SACO',
      'purchaseDate': purchaseDate(monthsAgo: 20),
      'warrantyMonths': 36,
      'purchasePrice': 449,
      'serialNumber': 'GSR-120-7714',
      'receiptNote': 'Receipt photo is in the Home album.',
    },
    {
      'id': 4,
      'productName': 'Car battery',
      'brandName': 'ACDelco',
      'category': 'vehicle',
      'storeName': 'Petromin Express',
      'purchaseDate': purchaseDate(monthsAgo: 5),
      'warrantyMonths': 18,
      'purchasePrice': 385,
      'serialNumber': '',
      'receiptNote': 'Warranty card is in the glove box.',
    },
    {
      'id': 5,
      'productName': 'Office chair',
      'brandName': 'IKEA',
      'category': 'furniture',
      'storeName': 'IKEA Dhahran',
      'purchaseDate': purchaseDate(monthsAgo: 8),
      'warrantyMonths': 120,
      'purchasePrice': 895,
      'serialNumber': '',
      'receiptNote': 'Order confirmation is in my email.',
    },
    {
      'id': 6,
      'productName': 'Laptop',
      'brandName': 'Lenovo',
      'category': 'electronics',
      'storeName': 'Jarir Bookstore',
      'purchaseDate': purchaseDate(monthsAgo: 15),
      'warrantyMonths': 12,
      'purchasePrice': 3899,
      'serialNumber': 'PF-3K9TQ2',
      'receiptNote': '',
    },
  ];
}
