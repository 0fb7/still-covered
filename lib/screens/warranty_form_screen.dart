import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/warranty.dart';
import '../models/warranty_validator.dart';
import '../providers/app_scope.dart';
import '../repositories/warranty_repository.dart';
import '../widgets/display_format.dart';

/// One form for both jobs: it edits [existingWarranty] when there is one,
/// and creates a new warranty otherwise.
class WarrantyFormScreen extends StatefulWidget {
  const WarrantyFormScreen({super.key, this.existingWarranty});

  final Warranty? existingWarranty;

  @override
  State<WarrantyFormScreen> createState() => _WarrantyFormScreenState();
}

class _WarrantyFormScreenState extends State<WarrantyFormScreen> {
  static const List<int> _commonWarrantyMonths = [12, 24, 36];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _productNameController;
  late final TextEditingController _brandNameController;
  late final TextEditingController _storeNameController;
  late final TextEditingController _warrantyMonthsController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _serialNumberController;
  late final TextEditingController _receiptNoteController;
  late ProductCategory _category;
  DateTime? _purchaseDate;

  /// No errors are shown until the first attempt to save.
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isSaving = false;

  bool get _isEditing => widget.existingWarranty != null;

  @override
  void initState() {
    super.initState();
    final warranty = widget.existingWarranty;
    _productNameController = TextEditingController(text: warranty?.productName);
    _brandNameController = TextEditingController(text: warranty?.brandName);
    _storeNameController = TextEditingController(text: warranty?.storeName);
    _warrantyMonthsController = TextEditingController(
      text: warranty?.warrantyMonths.toString(),
    );
    _purchasePriceController = TextEditingController(
      // 449.0 is shown as 449, and 49.5 stays 49.5.
      text: warranty?.purchasePrice.toString().replaceFirst(
        RegExp(r'\.0$'),
        '',
      ),
    );
    _serialNumberController = TextEditingController(
      text: warranty?.serialNumber,
    );
    _receiptNoteController = TextEditingController(text: warranty?.receiptNote);
    _category = warranty?.category ?? ProductCategory.electronics;
    _purchaseDate = warranty?.purchaseDate;
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _brandNameController.dispose();
    _storeNameController.dispose();
    _warrantyMonthsController.dispose();
    _purchasePriceController.dispose();
    _serialNumberController.dispose();
    _receiptNoteController.dispose();
    super.dispose();
  }

  Future<void> _choosePurchaseDate(FormFieldState<DateTime> dateField) async {
    final today = DateTime.now();
    final chosenDate = await showDatePicker(
      context: context,
      initialDate: _purchaseDate ?? today,
      firstDate: DateTime(today.year - 20),
      lastDate: today,
      helpText: 'Purchase date',
    );
    if (chosenDate == null || !mounted) return;
    setState(() => _purchaseDate = chosenDate);
    dateField.didChange(chosenDate);
  }

  Warranty _readForm() {
    return Warranty(
      id: widget.existingWarranty?.id,
      productName: _productNameController.text.trim(),
      brandName: _brandNameController.text.trim(),
      category: _category,
      storeName: _storeNameController.text.trim(),
      purchaseDate: _purchaseDate!,
      warrantyMonths: int.parse(_warrantyMonthsController.text.trim()),
      purchasePrice: double.parse(_purchasePriceController.text.trim()),
      serialNumber: _serialNumberController.text.trim(),
      receiptNote: _receiptNoteController.text.trim(),
    );
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final warrantyStore = AppScope.of(context).warrantyStore;
    final warranty = _readForm();
    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await warrantyStore.update(warranty);
      } else {
        await warrantyStore.create(warranty);
      }
      if (mounted) Navigator.pop(context);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Changes to ${warranty.productName} saved'
                : '${warranty.productName} added',
          ),
        ),
      );
    } on RepositoryException catch (error) {
      // The form stays open, so nothing the user typed is lost.
      if (mounted) setState(() => _isSaving = false);
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Not saved. ${error.message}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit warranty' : 'Add warranty'),
      ),
      body: SafeArea(
        // A Column builds every field, so validate() checks all of them.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SectionTitle('Product'),
                ..._buildProductFields(),
                const _SectionTitle('Cover'),
                ..._buildCoverFields(),
                const _SectionTitle('Purchase'),
                ..._buildPurchaseFields(),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(_saveButtonLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _saveButtonLabel {
    if (_isSaving) return 'Saving';
    return _isEditing ? 'Save changes' : 'Add warranty';
  }

  List<Widget> _buildProductFields() {
    return [
      _FormTextField(
        controller: _productNameController,
        label: 'Product name',
        hint: 'For example, Cordless drill',
        validator: WarrantyValidator.productName,
      ),
      _FormTextField(
        controller: _brandNameController,
        label: 'Brand',
        validator: WarrantyValidator.brandName,
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DropdownButtonFormField<ProductCategory>(
          initialValue: _category,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Category'),
          items: [
            for (final category in ProductCategory.values)
              DropdownMenuItem(
                value: category,
                child: Row(
                  children: [
                    Icon(categoryIcon(category), size: 20),
                    const SizedBox(width: 12),
                    Text(category.label),
                  ],
                ),
              ),
          ],
          onChanged: (category) => setState(() => _category = category!),
        ),
      ),
    ];
  }

  List<Widget> _buildCoverFields() {
    return [
      FormField<DateTime>(
        initialValue: _purchaseDate,
        validator: WarrantyValidator.purchaseDate,
        builder: (dateField) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _choosePurchaseDate(dateField),
            child: InputDecorator(
              isEmpty: _purchaseDate == null,
              decoration: InputDecoration(
                labelText: 'Purchase date',
                errorText: dateField.errorText,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: _purchaseDate == null
                  ? null
                  : Text(
                      formatDate(context, _purchaseDate!),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
            ),
          ),
        ),
      ),
      _FormTextField(
        controller: _warrantyMonthsController,
        label: 'Warranty length',
        suffixText: 'months',
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: WarrantyValidator.warrantyMonths,
      ),
      Wrap(
        spacing: 8,
        children: [
          for (final monthCount in _commonWarrantyMonths)
            ActionChip(
              label: Text('$monthCount months'),
              onPressed: () => _warrantyMonthsController.text = '$monthCount',
            ),
        ],
      ),
      const SizedBox(height: 8),
      _ExpiryPreview(
        purchaseDate: _purchaseDate,
        warrantyMonthsController: _warrantyMonthsController,
      ),
      const SizedBox(height: 12),
    ];
  }

  List<Widget> _buildPurchaseFields() {
    return [
      _FormTextField(
        controller: _storeNameController,
        label: 'Store',
        validator: WarrantyValidator.storeName,
      ),
      _FormTextField(
        controller: _purchasePriceController,
        label: 'Price',
        prefixText: 'SAR ',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        validator: WarrantyValidator.purchasePrice,
      ),
      _FormTextField(
        controller: _serialNumberController,
        label: 'Serial number (optional)',
      ),
      _FormTextField(
        controller: _receiptNoteController,
        label: 'Receipt and notes (optional)',
        hint: 'Where do you keep the receipt?',
        maximumLines: 3,
        textInputAction: TextInputAction.newline,
      ),
    ];
  }
}

/// Shows the last day of cover while the date and length are being filled in.
class _ExpiryPreview extends StatelessWidget {
  const _ExpiryPreview({
    required this.purchaseDate,
    required this.warrantyMonthsController,
  });

  final DateTime? purchaseDate;
  final TextEditingController warrantyMonthsController;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: warrantyMonthsController,
      builder: (context, _) {
        final enteredMonths = warrantyMonthsController.text;
        final canCalculate =
            purchaseDate != null &&
            WarrantyValidator.warrantyMonths(enteredMonths) == null;
        if (!canCalculate) return const SizedBox.shrink();

        final expiryDate = Warranty.calculateExpiryDate(
          purchaseDate!,
          int.parse(enteredMonths),
        );
        return Row(
          children: [
            Icon(Icons.event_available, size: 20, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Last day of cover: ${formatDate(context, expiryDate)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _FormTextField extends StatelessWidget {
  const _FormTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.prefixText,
    this.suffixText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.maximumLines = 1,
    this.textInputAction = TextInputAction.next,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? prefixText;
  final String? suffixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final int maximumLines;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixText: prefixText,
          suffixText: suffixText,
        ),
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: textInputAction,
        minLines: 1,
        maxLines: maximumLines,
        validator: validator,
      ),
    );
  }
}
