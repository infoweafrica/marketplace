import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/ai/domain/ai_listing_result.dart';
import 'package:weafrica_marketplace/src/features/marketplace/ai/presentation/widgets/generate_ai_button.dart';
import '../../domain/entities/seller_product_state.dart';
import '../providers/seller_product_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? existingProduct;
  const AddProductScreen({super.key, this.existingProduct});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  // Condition for AI input
  String _condition = 'New';

  // AI-generated content (for seller review)
  AIListingResult? _aiResult;
  bool _showAiPreview = false;

  bool get _isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final product = widget.existingProduct;
    if (product != null) {
      _nameCtrl.text = product.name;
      _descCtrl.text = product.description;
      _priceCtrl.text = product.price % 1 == 0
          ? product.price.toInt().toString()
          : product.price.toString();
      _stockCtrl.text = product.stockQuantity.toString();
      _locationCtrl.text = product.location ?? '';
      _condition = product.condition;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(sellerProductNotifierProvider.notifier).loadForEdit(product);
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notifier = ref.read(sellerProductNotifierProvider.notifier);
    final user = ref.watch(currentUserProvider);

    ref.listen<SellerProductState>(sellerProductNotifierProvider, (prev, next) async {
      if (next.isSuccess) {
        // Refresh user data so profile completion updates (total_listings incremented)
        try {
          await ref.read(authRepositoryProvider).refreshUser();
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isEditing
                  ? 'Product updated!'
                  : 'Product submitted! Pending admin approval.'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.go('/seller');
        }
      }
    });

    final state = ref.watch(sellerProductNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(_isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // -- Product Name --
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Product Name *',
                hintText: 'e.g. Nike Air Max',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) =>
                  notifier.updateField(SellerProductField.name, v),
            ),
            const SizedBox(height: 16),

            // -- Description --
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description *',
                hintText: 'Describe your product...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) =>
                  notifier.updateField(SellerProductField.description, v),
            ),
            const SizedBox(height: 16),

            // -- Price & Category Row --
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Price *',
                      prefixText: 'MWK ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (v) =>
                        notifier.updateField(SellerProductField.price, v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    // Constrained to the exact slugs every category browse
                    // screen filters on — this is what was broken before:
                    // free text here meant posted products never matched
                    // any category screen's filter.
                    initialValue: state.category.isNotEmpty ? state.category : null,
                    decoration: InputDecoration(
                      labelText: 'Category *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    isExpanded: true,
                    hint: const Text('Select'),
                    items: AppConstants.productCategories
                        .map((entry) => DropdownMenuItem(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        notifier.updateField(SellerProductField.category, v);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // -- Condition & Stock Row --
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _condition,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Condition',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'New', child: Text('New')),
                      DropdownMenuItem(
                          value: 'Used - Like New',
                          child: Text('Used - Like New')),
                      DropdownMenuItem(
                          value: 'Used - Good',
                          child: Text('Used - Good')),
                      DropdownMenuItem(
                          value: 'Used - Fair',
                          child: Text('Used - Fair')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _condition = v);
                        notifier.updateField(SellerProductField.condition, v);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Stock',
                      hintText: '1',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (v) =>
                        notifier.updateField(SellerProductField.stock, v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // -- Location --
            TextField(
              controller: _locationCtrl,
              decoration: InputDecoration(
                labelText: 'Location',
                hintText: 'Lilongwe',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
              onChanged: (v) =>
                  notifier.updateField(SellerProductField.location, v),
            ),
            const SizedBox(height: 24),

            // -- ✨ AI Generate Button --
            GenerateAIButton(
              productInput: AIProductInput(
                name: state.name,
                category: state.category.isNotEmpty ? state.category : 'General',
                condition: _condition,
                price: state.price,
                location: state.location.isNotEmpty
                    ? state.location
                    : 'Malawi',
              ),
              userId: user?.uid ?? '',
              onGenerated: (result) {
                setState(() {
                  _aiResult = result;
                  _showAiPreview = true;
                });

                // Auto-fill title and description
                _nameCtrl.text = result.title;
                notifier.updateField(SellerProductField.name, result.title);

                _descCtrl.text = result.description;
                notifier.updateField(
                    SellerProductField.description, result.description);

                // Show success snackbar
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                        '✨ AI generated! Review and edit before posting.'),
                    backgroundColor: theme.colorScheme.primary,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              onCreditsExhausted: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                        'No AI credits left. Upgrade to Premium for 100/month.'),
                    backgroundColor: Colors.orange,
                    behavior: SnackBarBehavior.floating,
                    action: SnackBarAction(
                      label: 'Upgrade',
                      textColor: Colors.white,
                      onPressed: () {
                        // TODO: Navigate to upgrade/subscription screen
                      },
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // -- 📝 AI Generated Content Preview --
            if (_showAiPreview && _aiResult != null) ...[
              _buildAIPreviewSection(theme),
              const SizedBox(height: 20),
            ],

            // -- Product Images --
            Text('Product Images', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (_isEditing &&
                state.selectedImages.isEmpty &&
                state.existingImageUrls.isNotEmpty) ...[
              _buildExistingImagesPreview(theme, state, notifier),
              const SizedBox(height: 8),
              Text(
                'Current photos shown above. Tap "Replace photos" to upload new ones.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else if (state.selectedImages.isEmpty)
              _buildImagePicker(theme, notifier)
            else
              _buildImageGrid(theme, state, notifier),
            if (!(_isEditing &&
                state.selectedImages.isEmpty &&
                state.existingImageUrls.isNotEmpty)) ...[
              const SizedBox(height: 8),
              Text(
                '${state.selectedImages.length}/5 images selected',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // -- Error --
            if (state.error != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  state.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),

            // -- Submit Button --
            LoadingButton(
              isLoading: state.isSubmitting,
              onPressed: () => _isEditing
                  ? notifier.updateExisting(widget.existingProduct!.id)
                  : notifier.submit(
                      user?.uid ?? '',
                      user?.displayName ?? 'Seller',
                    ),
              label: _isEditing ? 'Save Changes' : 'Submit Product',
              icon: _isEditing ? Icons.save : Icons.cloud_upload,
            ),
          ],
        ),
      ),
    );
  }

  // -- AI Preview Section --
  Widget _buildAIPreviewSection(ThemeData theme) {
    final result = _aiResult!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary.withAlpha(80)),
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.primaryContainer.withAlpha(40),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                'AI-Generated Content (Review Before Posting)',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () => setState(() => _showAiPreview = false),
                child: Icon(Icons.close, size: 18, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const Divider(height: 20),

          // Facebook Post
          _buildSocialPostTile(
            theme,
            icon: Icons.facebook,
            label: 'Facebook Marketplace Post',
            content: result.facebookPost,
            color: const Color(0xFF1877F2),
          ),
          const SizedBox(height: 12),

          // WhatsApp Post
          _buildSocialPostTile(
            theme,
            icon: Icons.chat,
            label: 'WhatsApp Broadcast',
            content: result.whatsappPost,
            color: const Color(0xFF25D366),
          ),
          const SizedBox(height: 12),

          // Hashtags
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Icon(Icons.tag, size: 14, color: theme.colorScheme.primary),
              const SizedBox(width: 4),
              ...result.hashtags.map(
                (tag) => Chip(
                  label: Text(tag,
                      style: const TextStyle(fontSize: 11)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  backgroundColor: theme.colorScheme.primary.withAlpha(20),
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSocialPostTile(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required String content,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.colorScheme.outline.withAlpha(60)),
          ),
          child: Text(
            content,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    );
  }

  // -- Image Picker --
  Widget _buildImagePicker(ThemeData theme, SellerProductNotifier notifier) {
    return InkWell(
      onTap: () => notifier.pickImages(),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline, width: 1.5),
          borderRadius: BorderRadius.circular(12),
          color: theme.colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate,
              size: 40,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Text('Tap to add images', style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  // -- Existing Images Preview (edit mode) --
  Widget _buildExistingImagesPreview(
    ThemeData theme,
    SellerProductState state,
    SellerProductNotifier notifier,
  ) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: state.existingImageUrls.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == state.existingImageUrls.length) {
            return InkWell(
              onTap: () => notifier.pickImages(),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.primary),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.sync, color: theme.colorScheme.primary, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      'Replace\nphotos',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final url = state.existingImageUrls[index];
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 100,
                height: 100,
                color: Colors.grey[300],
                child: const Icon(Icons.image),
              ),
            ),
          );
        },
      ),
    );
  }

  // -- Image Grid --
  Widget _buildImageGrid(
    ThemeData theme,
    SellerProductState state,
    SellerProductNotifier notifier,
  ) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: state.selectedImages.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == state.selectedImages.length) {
            return InkWell(
              onTap: () => notifier.pickImages(),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outline),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.add,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
              ),
            );
          }
          final image = state.selectedImages[index];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  image.path,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 100,
                    height: 100,
                    color: Colors.grey[300],
                    child: const Icon(Icons.image),
                  ),
                ),
              ),
              Positioned(
                top: -4,
                right: -4,
                child: InkWell(
                  onTap: () => notifier.removeImage(index),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(blurRadius: 4, color: Colors.black26),
                      ],
                    ),
                    child: Icon(
                      Icons.close,
                      size: 14,
                      color: Colors.red.shade400,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}