import 'package:flutter/material.dart';
import 'recipes.dart';

class ShoppingItem {
  final String name;
  final String? unit;
  final double quantity;
  const ShoppingItem({required this.name, this.unit, required this.quantity});

  ShoppingItem copyWith({double? quantity}) =>
      ShoppingItem(name: name, unit: unit, quantity: quantity ?? this.quantity);
}

class ShoppingList extends ChangeNotifier {
  ShoppingList._();
  static final instance = ShoppingList._();
  final Map<String, ShoppingItem> _items = {};
  List<ShoppingItem> get items =>
      _items.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  String _key(String name, String? unit) =>
      '${name.toLowerCase()}|${unit ?? ''}';

  void addIngredients(List<Ingredient> ingredients) {
    for (final ing in ingredients) {
      final k = _key(ing.name, ing.unit);
      final existing = _items[k];
      if (existing == null) {
        _items[k] = ShoppingItem(
          name: ing.name,
          unit: ing.unit,
          quantity: ing.quantity,
        );
      } else {
        _items[k] = existing.copyWith(
          quantity: existing.quantity + ing.quantity,
        );
      }
    }
    notifyListeners();
  }

  void addManual({
    required String name,
    required double quantity,
    String? unit,
  }) {
    final k = _key(name, unit);
    final existing = _items[k];
    if (existing == null) {
      _items[k] = ShoppingItem(name: name, unit: unit, quantity: quantity);
    } else {
      _items[k] = existing.copyWith(quantity: existing.quantity + quantity);
    }
    notifyListeners();
  }

  void inc(String key) {
    final it = _items[key];
    if (it == null) return;
    _items[key] = it.copyWith(quantity: it.quantity + 1);
    notifyListeners();
  }

  void dec(String key) {
    final it = _items[key];
    if (it == null) return;
    final q = it.quantity - 1;
    _items[key] = it.copyWith(quantity: q < 1 ? 1 : q);
    notifyListeners();
  }

  void remove(String key) {
    _items.remove(key);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }

  List<MapEntry<String, ShoppingItem>> get entries => _items.entries.toList()
    ..sort(
      (a, b) =>
          a.value.name.toLowerCase().compareTo(b.value.name.toLowerCase()),
    );
}

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});
  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  Future<void> _openAddDialog() async {
    final name = TextEditingController();
    final qty = TextEditingController();
    final unit = TextEditingController(text: 'pcs');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Přidat položku'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Název',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Povinné' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: qty,
                      decoration: const InputDecoration(
                        labelText: 'Množství',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Povinné';
                        final d = double.tryParse(v);
                        if (d == null || d <= 0) return '> 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: unit,
                      decoration: const InputDecoration(
                        labelText: 'Jednotka',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Zrušit'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                ShoppingList.instance.addManual(
                  name: name.text.trim(),
                  quantity: double.parse(qty.text),
                  unit: unit.text.trim().isEmpty ? null : unit.text.trim(),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Přidat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nákupní seznam'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Vymazat vše?'),
                  content: const Text('Opravdu chcete smazat všechny položky?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Ne'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Ano'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                ShoppingList.instance.clear();
              }
            },
            tooltip: 'Vymazat vše',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: ShoppingList.instance,
              builder: (context, _) {
                final entries = ShoppingList.instance.entries;
                if (entries.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.shopping_cart_outlined, size: 48),
                        SizedBox(height: 8),
                        Text('Seznam je prázdný'),
                        SizedBox(height: 4),
                        Text('Tip: přidejte ingredience z detailu receptu'),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    final key = e.key;
                    final it = e.value;
                    return Dismissible(
                      key: ValueKey(key),
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => ShoppingList.instance.remove(key),
                      child: ListTile(
                        title: Text(it.name),
                        subtitle: Text(it.unit ?? ''),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove),
                              onPressed: () => ShoppingList.instance.dec(key),
                            ),
                            Text(
                              it.quantity.toStringAsFixed(
                                it.quantity % 1 == 0 ? 0 : 2,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () => ShoppingList.instance.inc(key),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('Přidat položku'),
      ),
    );
  }
}
