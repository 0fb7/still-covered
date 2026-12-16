/// Validation rules of the warranty form. Each method returns the message to
/// show, or null when the value is valid.
class WarrantyValidator {
  WarrantyValidator._();

  static const int maximumWarrantyMonths = 240;
  static const double maximumPrice = 1000000;

  static String? productName(String? value) {
    final productName = value?.trim() ?? '';
    if (productName.isEmpty) return 'Enter the product name.';
    if (productName.length < 3) return 'Use at least 3 characters.';
    return null;
  }

  static String? brandName(String? value) {
    return _isBlank(value) ? 'Enter the brand.' : null;
  }

  static String? storeName(String? value) {
    return _isBlank(value) ? 'Enter the store you bought it from.' : null;
  }

  static String? purchaseDate(DateTime? value) {
    return value == null ? 'Choose the purchase date.' : null;
  }

  static String? warrantyMonths(String? value) {
    if (_isBlank(value)) return 'Enter the warranty length.';
    final monthCount = int.tryParse(value!.trim());
    if (monthCount == null ||
        monthCount < 1 ||
        monthCount > maximumWarrantyMonths) {
      return 'Enter 1 to $maximumWarrantyMonths months.';
    }
    return null;
  }

  static String? purchasePrice(String? value) {
    if (_isBlank(value)) return 'Enter the price.';
    final price = double.tryParse(value!.trim());
    if (price == null || price <= 0) return 'Enter a price above 0.';
    if (price > maximumPrice) return 'This price is too high.';
    return null;
  }

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;
}
