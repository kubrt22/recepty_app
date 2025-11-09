import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'shopping_list.dart';

class Ingredient {
  final String name;
  final double quantity;
  final String? unit;
  const Ingredient({required this.name, required this.quantity, this.unit});

  Ingredient copyWith({double? quantity}) =>
      Ingredient(name: name, quantity: quantity ?? this.quantity, unit: unit);

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
    name: json['name'] as String,
    quantity: (json['quantity'] as num).toDouble(),
    unit: json['unit'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'unit': unit,
  };
}

class Recipe {
  final String id;
  final String name;
  final String category;
  final String image;
  final int time;
  final int servings;
  final List<Ingredient> ingredients;
  final List<String> steps;
  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.image,
    required this.time,
    required this.servings,
    required this.ingredients,
    required this.steps,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
    id: json['id'] as String,
    name: json['name'] as String,
    category: json['category'] as String,
    image: json['image'] as String,
    time: json['time'] as int,
    servings: json['servings'] as int,
    ingredients: (json['ingredients'] as List<dynamic>)
        .map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
        .toList(),
    steps: (json['steps'] as List<dynamic>).cast<String>(),
  );
}

class RecipeStore extends ChangeNotifier {
  RecipeStore._();
  static final instance = RecipeStore._();

  List<Recipe> _recipes = [];
  bool _loaded = false;
  String _search = '';

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/data/recipes.json');
    final data = jsonDecode(raw) as List<dynamic>;
    _recipes = data
        .map((e) => Recipe.fromJson(e as Map<String, dynamic>))
        .toList();
    _loaded = true;
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value.trim().toLowerCase();
    notifyListeners();
  }

  List<Recipe> get all => _recipes;

  List<Recipe> get filtered {
    if (_search.isEmpty) return _recipes;
    return _recipes.where((r) {
      final n = r.name.toLowerCase();
      final c = r.category.toLowerCase();
      return n.contains(_search) || c.contains(_search);
    }).toList();
  }
}

class RecipesPage extends StatefulWidget {
  const RecipesPage({super.key});
  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  @override
  void initState() {
    super.initState();
    RecipeStore.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recepty')),
      body: AnimatedBuilder(
        animation: RecipeStore.instance,
        builder: (context, _) {
          final store = RecipeStore.instance;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Vyhledat',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: store.setSearch,
                ),
              ),
              Expanded(
                child: store.filtered.isEmpty
                    ? const Center(child: Text('Zkuste upravit vyhledávání'))
                    : ListView.builder(
                        itemCount: store.filtered.length,
                        itemBuilder: (context, i) {
                          final r = store.filtered[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RecipeDetailPage(recipe: r),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Hero(
                                    tag: r.id,
                                    child: SizedBox(
                                      width: 100,
                                      height: 100,
                                      child: ClipRRect(
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(4),
                                          bottomLeft: Radius.circular(4),
                                        ),
                                        child: Image.network(
                                          r.image,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.name,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${r.time} min • ${r.servings} porcí',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class RecipeDetailPage extends StatefulWidget {
  final Recipe recipe;
  const RecipeDetailPage({super.key, required this.recipe});

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  late int currentServings;
  @override
  void initState() {
    super.initState();
    currentServings = widget.recipe.servings;
  }

  List<Ingredient> scaledIngredients() {
    final factor = currentServings / widget.recipe.servings;
    return widget.recipe.ingredients
        .map((ing) => ing.copyWith(quantity: ing.quantity * factor))
        .toList();
  }

  void addToShoppingList() {
    ShoppingList.instance.addIngredients(scaledIngredients());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ingredience přidány do seznamu')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final ingredients = scaledIngredients();
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addToShoppingList,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Přidat ingredience'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: r.id,
              child: Image.network(
                r.image,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text('${r.category} • ${r.time} min'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Porce:'),
                      IconButton(
                        onPressed: () => setState(() {
                          if (currentServings > 1) currentServings--;
                        }),
                        icon: const Icon(Icons.remove),
                      ),
                      Text('$currentServings'),
                      IconButton(
                        onPressed: () => setState(() {
                          currentServings++;
                        }),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ingredience',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ...ingredients.map(
                    (ing) => ListTile(
                      dense: true,
                      title: Text(ing.name),
                      trailing: Text(
                        '${ing.quantity.toStringAsFixed(ing.quantity % 1 == 0 ? 0 : 2)} ${ing.unit ?? ''}'
                            .trim(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Postup',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ...r.steps.asMap().entries.map(
                    (e) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        child: Text('${e.key + 1}'),
                      ),
                      title: Text(e.value),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
