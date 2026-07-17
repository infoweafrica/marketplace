import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/ai_seller_service.dart';
import '../../domain/ai_listing_result.dart';
import '../providers/ai_credits_provider.dart';

/// A button that triggers AI generation for product listing content.
///
/// Displays remaining AI credits, shows loading state during generation,
/// and calls [onGenerated] with the AI-generated listing result.
class GenerateAIButton extends ConsumerStatefulWidget {
  final AIProductInput productInput;
  final String userId;
  final ValueChanged<AIListingResult> onGenerated;
  final VoidCallback? onCreditsExhausted;

  const GenerateAIButton({
    super.key,
    required this.productInput,
    required this.userId,
    required this.onGenerated,
    this.onCreditsExhausted,
  });

  @override
  ConsumerState<GenerateAIButton> createState() => _GenerateAIButtonState();
}

class _GenerateAIButtonState extends ConsumerState<GenerateAIButton> {
  bool _isGenerating = false;
  String? _errorMessage;

  Future<void> _generate() async {
    // Validate input
    if (widget.productInput.name.isEmpty) {
      setState(() => _errorMessage = 'Enter a product name first');
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(aiSellerServiceProvider);
      final response = await service.generateListing(
        product: widget.productInput,
        userId: widget.userId,
      );

      if (!mounted) return;

      setState(() => _isGenerating = false);

      // Update credits provider
      ref.read(aiCreditsProvider(widget.userId).notifier).fetchCredits();

      // Fire callback with AI result
      widget.onGenerated(response.listing);
    } on AIServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorMessage = e.message;
      });

      if (e.creditsRemaining != null && e.creditsRemaining! <= 0) {
        widget.onCreditsExhausted?.call();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorMessage = 'Something went wrong. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final creditsState = ref.watch(aiCreditsProvider(widget.userId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Credits badge
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: creditsState.credits > 0
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: creditsState.credits > 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${creditsState.credits} AI credits left',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: creditsState.credits > 0
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // AI Generate Button
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed:
                (_isGenerating || creditsState.credits <= 0) ? null : _generate,
            icon: _isGenerating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome, size: 20),
            label: Text(
              _isGenerating ? 'Generating...' : 'Generate with AI',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.primary,
              side: BorderSide(color: theme.colorScheme.primary.withAlpha(80)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: theme.colorScheme.primary.withAlpha(12),
            ),
          ),
        ),

        // Error message
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer.withAlpha(120),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline,
                    size: 16, color: theme.colorScheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Credits exhausted CTA
        if (creditsState.credits <= 0) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: widget.onCreditsExhausted,
            icon: const Icon(Icons.upgrade, size: 16),
            label: const Text('Upgrade to get more AI credits'),
          ),
        ],
      ],
    );
  }
}