import 'package:material_ui/material_ui.dart';

import 'product.dart';
import 'product_form.dart';
import 'product_repository.dart';

void main() => runApp(ShelfStockApp(repository: ProductRepository()));

const _teal = Color(0xff086754);
const _ink = Color(0xff142b27);

class ShelfStockApp extends StatelessWidget {
  const ShelfStockApp({super.key, required this.repository});

  final ProductRepository repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Shelf Stock',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: _teal),
      scaffoldBackgroundColor: const Color(0xfff1f5f2),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xfff1f5f2)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    home: InventoryScreen(repository: repository),
  );
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.repository});

  final ProductRepository repository;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchForm = GlobalKey<FormState>();
  final _barcode = TextEditingController();
  List<Product>? _inventory;
  String? _matchedBarcode;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run(_refresh);
  }

  @override
  void dispose() {
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) _notify('Could not access inventory. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    final products = await widget.repository.list();
    if (mounted) setState(() => _inventory = products);
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearSearch() {
    _searchForm.currentState?.reset();
    _barcode.clear();
    setState(() => _matchedBarcode = null);
  }

  Future<void> _search() async {
    if (!_searchForm.currentState!.validate()) return;
    final barcode = _barcode.text.trim();
    FocusScope.of(context).unfocus();
    final found = await widget.repository.find(barcode);
    if (!mounted) return;
    setState(() => _matchedBarcode = found?.barcode);
    if (found != null) return;

    final add = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Barcode not in inventory'),
        content: const Text(
          'Product not found. Would you like to add a new product?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add product'),
          ),
        ],
      ),
    );
    if (mounted && add == true) await _form(initialBarcode: barcode);
  }

  Future<void> _form({Product? product, String initialBarcode = ''}) async {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final saved = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductForm(
          repository: widget.repository,
          product: product,
          initialBarcode: initialBarcode,
        ),
      ),
    );
    if (!mounted || saved == null) return;
    if (_matchedBarcode != null && _matchedBarcode == product?.barcode) {
      _barcode.text = saved.barcode;
      setState(() => _matchedBarcode = saved.barcode);
    } else {
      _clearSearch();
    }
    await _refresh();
    if (mounted) {
      _notify(product == null ? 'Product added.' : 'Product updated.');
    }
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Remove “${product.name}” from inventory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await widget.repository.delete(product.barcode);
    if (!mounted) return;
    if (_matchedBarcode == product.barcode) _clearSearch();
    await _refresh();
    if (mounted) _notify('Product deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final inventory = _inventory;
    final items = inventory
        ?.where(
          (item) => _matchedBarcode == null || item.barcode == _matchedBarcode,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Shelf Stock',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: const Icon(Icons.inventory_2_outlined, color: _teal),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final side = bounds.maxWidth > 1120
                ? (bounds.maxWidth - 1080) / 2
                : 20.0;
            final wide =
                bounds.maxWidth >= 700 &&
                MediaQuery.textScalerOf(context).scale(16) <= 17;
            return CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 16),
                  sliver: SliverToBoxAdapter(child: _searchPanel(wide)),
                ),
                if (_busy && inventory == null)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 12),
                  sliver: SliverToBoxAdapter(
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _matchedBarcode == null
                              ? 'Inventory'
                              : 'Search results',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: _ink,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : () => _run(() => _form()),
                          icon: const Icon(Icons.add),
                          label: const Text('Add product'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (items == null || items.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(side, 4, side, 24),
                    sliver: SliverToBoxAdapter(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: items == null
                              ? (_busy
                                    ? const Text('Loading inventory…')
                                    : TextButton(
                                        onPressed: () => _run(_refresh),
                                        child: const Text(
                                          'Retry loading inventory',
                                        ),
                                      ))
                              : const Text(
                                  'Inventory is empty. Add a product to get started.',
                                ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(side, 4, side, 24),
                    sliver: wide
                        ? SliverGrid.builder(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 560,
                                  mainAxisExtent: 300,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                            itemCount: items.length,
                            itemBuilder: (_, index) => _card(items[index]),
                          )
                        : SliverList.separated(
                            itemCount: items.length,
                            itemBuilder: (_, index) => _card(items[index]),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                          ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _searchPanel(bool wide) {
    final input = TextFormField(
      controller: _barcode,
      enabled: !_busy,
      decoration: const InputDecoration(
        labelText: 'Barcode',
        hintText: 'Enter a barcode',
        prefixIcon: Icon(Icons.qr_code_2),
      ),
      textInputAction: TextInputAction.search,
      onFieldSubmitted: (_) => _run(_search),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Enter a barcode.' : null,
    );
    final button = FilledButton.icon(
      onPressed: _busy ? null : () => _run(_search),
      icon: const Icon(Icons.search),
      label: const Text('Search'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        backgroundColor: const Color(0xffc4f477),
        foregroundColor: _ink,
        disabledBackgroundColor: const Color(0xff53716b),
        disabledForegroundColor: Colors.white,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xff123a32),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _searchForm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Barcode lookup',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: input),
                    const SizedBox(width: 12),
                    button,
                  ],
                )
              else ...[
                input,
                const SizedBox(height: 10),
                button,
              ],
              if (_matchedBarcode != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _busy ? null : _clearSearch,
                    icon: const Icon(Icons.clear),
                    label: const Text('Show all products'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xffd3f9a6),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(Product product) => _ProductCard(
    product: product,
    onEdit: _busy ? null : () => _run(() => _form(product: product)),
    onDelete: _busy ? null : () => _run(() => _delete(product)),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, this.onEdit, this.onDelete});

  final Product product;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stock = product.stock;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${product.category} · ${product.barcode}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              money(product.price),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: _teal,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${money(product.unitPrice)} unit price · ${product.taxRate}% tax',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              stock == null
                  ? 'Stock not specified'
                  : stock == 0
                  ? 'Out of stock'
                  : 'In stock: $stock',
              style: TextStyle(
                color: stock == 0 ? theme.colorScheme.error : _teal,
              ),
            ),
            const Divider(),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
