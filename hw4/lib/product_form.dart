import 'package:material_ui/material_ui.dart';

import 'product.dart';
import 'product_repository.dart';

String money(double amount) => '₺${amount.toStringAsFixed(2)}';

class ProductForm extends StatefulWidget {
  const ProductForm({
    super.key,
    required this.repository,
    this.product,
    this.initialBarcode = '',
  });

  final ProductRepository repository;
  final Product? product;
  final String initialBarcode;

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _form = GlobalKey<FormState>();
  final _barcodeField = GlobalKey<FormFieldState<String>>();
  late final _barcode = TextEditingController(
    text: widget.product?.barcode ?? widget.initialBarcode,
  );
  late final _name = TextEditingController(text: widget.product?.name);
  late final _category = TextEditingController(text: widget.product?.category);
  late final _unit = TextEditingController(
    text: widget.product?.unitPrice.toStringAsFixed(2),
  );
  late final _tax = TextEditingController(
    text: widget.product?.taxRate.toString() ?? '0',
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock?.toString(),
  );

  bool _saving = false;
  String? _barcodeError;

  double? get _unitPrice {
    final text = _unit.text.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) return null;
    final value = double.tryParse(text);
    return value != null && value <= 999999999.99 ? value : null;
  }

  int? _wholeNumber(String text) {
    final trimmed = text.trim();
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
    return int.tryParse(trimmed);
  }

  int? get _taxRate {
    final rate = _wholeNumber(_tax.text);
    return rate != null && rate <= 100 ? rate : null;
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  Future<void> _save() async {
    if (_saving) return;
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      _revealField(invalid.first.context);
      return;
    }
    final product = Product(
      barcode: _barcode.text.trim(),
      name: _name.text.trim(),
      category: _category.text.trim(),
      unitPrice: _unitPrice!,
      taxRate: _taxRate!,
      stock: _wholeNumber(_stock.text),
    );

    setState(() => _saving = true);
    try {
      await widget.repository.save(
        product,
        originalBarcode: widget.product?.barcode,
      );
      if (mounted) Navigator.pop(context, product);
    } on DuplicateBarcode {
      if (mounted) {
        setState(
          () => _barcodeError = 'This barcode already belongs to a product.',
        );
        final field = _barcodeField.currentContext;
        if (field != null && field.mounted) _revealField(field);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the product. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _revealField(BuildContext field) {
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (field.mounted) {
        Scrollable.ensureVisible(
          field,
          duration: const Duration(milliseconds: 180),
        );
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _barcode,
      _name,
      _category,
      _unit,
      _tax,
      _stock,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unitPrice = _unitPrice;
    final taxRate = _taxRate;
    final price = unitPrice == null || taxRate == null
        ? null
        : Product.taxInclusivePrice(unitPrice, taxRate);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.product == null ? 'Add product' : 'Edit product'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Product details',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: _barcodeField,
                        controller: _barcode,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: 'Barcode',
                          prefixIcon: const Icon(Icons.qr_code_2),
                          errorText: _barcodeError,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: _required,
                        onChanged: (_) {
                          if (_barcodeError != null) {
                            setState(() => _barcodeError = null);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _name,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Product name',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _category,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _unit,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Unit price',
                          prefixText: '₺ ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (_) => _unitPrice == null
                            ? 'Enter a valid price with up to two decimal places.'
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tax,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Tax rate',
                          suffixText: '%',
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: (_) => _taxRate == null
                            ? 'Enter a tax rate from 0 to 100.'
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _stock,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Stock (optional)',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            value!.trim().isNotEmpty &&
                                _wholeNumber(value) == null
                            ? 'Enter a non-negative whole number.'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      Card(
                        color: theme.colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Price including tax'),
                            trailing: Text(
                              price == null ? '—' : money(price),
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _saving || _barcodeError != null
                            ? null
                            : _save,
                        icon: const Icon(Icons.check),
                        label: Text(_saving ? 'Saving…' : 'Save'),
                      ),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
