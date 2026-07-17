import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_provider.dart';

/// Provider for the current search input text
final searchInputProvider = StateProvider<String>((ref) => '');

/// Debounced search suggestions — queries Supabase as the user types
final searchSuggestionsProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) async {
      if (query.length < 2) return [];
      final repository = ref.watch(productRepositoryProvider);
      return repository.searchProducts(query, limit: 8);
    });

/// Locally-persisted recent searches (in-memory for simplicity)
final recentSearchesProvider = StateProvider<List<String>>((ref) => []);

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    // Auto-focus the search field when the screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final text = _searchController.text.trim();
    ref.read(searchInputProvider.notifier).state = text;

    // Debounce: wait 300ms after the user stops typing before querying
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (text.isNotEmpty) {
        ref.invalidate(searchSuggestionsProvider(text));
      }
    });
  }

  void _submitSearch(String query) {
    if (query.isEmpty) return;

    // Add to recent searches (avoid duplicates, keep last 10)
    final recent = ref.read(recentSearchesProvider);
    final updated = [query, ...recent.where((r) => r != query)];
    if (updated.length > 10) updated.removeLast();
    ref.read(recentSearchesProvider.notifier).state = updated;

    // Navigate to search results (reuse buyer home with a search filter)
    ref.read(productFilterProvider.notifier).state = ProductFilter(
      searchQuery: query,
      sortBy: 'newest',
    );

    // Dismiss keyboard and clear focus
    _focusNode.unfocus();

    // Navigate back to show results
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchInputProvider);
    final suggestionsAsync = query.length >= 2
        ? ref.watch(searchSuggestionsProvider(query))
        : null;
    final recentSearches = ref.watch(recentSearchesProvider);
    final theme = Theme.of(context);

    // Determine what to show below the search bar
    final bool showSuggestions = query.length >= 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F1115)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Container(
          height: 46,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F4),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 14, right: 4),
                child: Icon(Icons.search, color: Color(0xFF6B7280), size: 22),
              ),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  autofocus: true,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF0F1115),
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search WeAfrica',
                    hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onSubmitted: _submitSearch,
                ),
              ),
              if (query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    ref.read(searchInputProvider.notifier).state = '';
                  },
                  child: const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(
                      Icons.close,
                      color: Color(0xFF6B7280),
                      size: 20,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      body: _buildBody(
        query,
        suggestionsAsync,
        recentSearches,
        showSuggestions,
        theme,
      ),
    );
  }

  Widget _buildBody(
    String query,
    AsyncValue<List<Product>>? suggestionsAsync,
    List<String> recentSearches,
    bool showSuggestions,
    ThemeData theme,
  ) {
    // Show loading spinner while suggestions are being fetched
    if (showSuggestions && suggestionsAsync != null) {
      return suggestionsAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 40),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (err, _) => _buildSuggestionsList([], query, theme),
        data: (suggestions) => _buildSuggestionsList(suggestions, query, theme),
      );
    }

    // No query: show recent searches
    return _buildRecentSearches(recentSearches, theme);
  }

  Widget _buildSuggestionsList(
    List<Product> suggestions,
    String query,
    ThemeData theme,
  ) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Header: tap the query itself to submit full search
        if (query.isNotEmpty)
          Material(
            color: Colors.white,
            child: InkWell(
              onTap: () => _submitSearch(query),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search,
                      color: Color(0xFF6B7280),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        query,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F1115),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      color: Color(0xFF9CA3AF),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (suggestions.isEmpty && query.length >= 2)
          Padding(
            padding: const EdgeInsets.only(top: 60),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                    'No results for "$query"',
                    style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try a different search term',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ),
        if (suggestions.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Suggestions',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280),
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...suggestions.map(
            (product) => _SuggestionTile(
              product: product,
              query: query,
              onTap: () => _submitSearch(product.name),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRecentSearches(List<String> recentSearches, ThemeData theme) {
    if (recentSearches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Search for products, services & more',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent searches',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F1115),
              ),
            ),
            TextButton(
              onPressed: () {
                ref.read(recentSearchesProvider.notifier).state = [];
              },
              child: const Text(
                'Clear all',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...recentSearches.map(
          (search) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.history, color: Color(0xFF6B7280)),
            title: Text(
              search,
              style: const TextStyle(fontSize: 15, color: Color(0xFF0F1115)),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18, color: Color(0xFF9CA3AF)),
              onPressed: () {
                final updated = List<String>.from(recentSearches)
                  ..remove(search);
                ref.read(recentSearchesProvider.notifier).state = updated;
              },
            ),
            onTap: () {
              _searchController.text = search;
              _submitSearch(search);
            },
          ),
        ),
      ],
    );
  }
}

/// A single auto-suggestion tile showing the product name, price, and category
class _SuggestionTile extends StatelessWidget {
  final Product product;
  final String query;
  final VoidCallback onTap;

  const _SuggestionTile({
    required this.product,
    required this.query,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F3F4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.search,
                  color: Color(0xFF6B7280),
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF0F1115),
                        ),
                        children: _highlightMatch(product.name, query),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          product.categoryName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                        if (product.currency.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${product.currency} ${product.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F1115),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                color: Color(0xFF9CA3AF),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Highlight the matching portion of text in bold
  List<TextSpan> _highlightMatch(String text, String query) {
    if (query.isEmpty) return [TextSpan(text: text)];

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final index = lowerText.indexOf(lowerQuery);

    if (index < 0) return [TextSpan(text: text)];

    return [
      TextSpan(text: text.substring(0, index)),
      TextSpan(
        text: text.substring(index, index + query.length),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      TextSpan(text: text.substring(index + query.length)),
    ];
  }
}
