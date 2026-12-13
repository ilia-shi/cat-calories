import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/widgets/form/labeled_field.dart';
import 'package:cat_calories_core/features/products/domain/product_repository_interface.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:flutter/material.dart';

const int maxProductCode = 9999;

/// The product's "Code" field: suggests the profile's next free code and,
/// through [ProductCodeFieldState.check], refuses a code another product has.
class ProductCodeField extends StatefulWidget {
  final TextEditingController controller;
  final Profile? profile;

  /// The edited product, so its own code does not count as taken.
  final String? productId;
  final ProductRepositoryInterface? repository;

  const ProductCodeField({
    super.key,
    required this.controller,
    required this.profile,
    this.productId,
    this.repository,
  });

  @override
  State<ProductCodeField> createState() => ProductCodeFieldState();
}

class ProductCodeFieldState extends State<ProductCodeField> {
  late final ProductRepositoryInterface _products =
      widget.repository ?? locator.get<ProductRepositoryInterface>();
  int? _nextFree;
  String? _error;

  int? get code => int.tryParse(widget.controller.text.trim());

  @override
  void initState() {
    super.initState();
    _loadNextFree();
  }

  @override
  void didUpdateWidget(ProductCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?.id != widget.profile?.id) {
      _loadNextFree();
    }
  }

  Future<void> _loadNextFree() async {
    final profile = widget.profile;
    if (profile == null) {
      return;
    }
    final next = await _products.nextFreeCode(profile);
    if (mounted) {
      setState(() => _nextFree = next);
    }
  }

  /// Shows why the code cannot be saved and returns false, or returns true
  /// for an empty field or a free code.
  Future<bool> check() async {
    final error = await _findError();
    if (mounted) {
      setState(() => _error = error);
    }
    return error == null;
  }

  Future<String?> _findError() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty) {
      return null;
    }
    final value = int.tryParse(text);
    if (value == null || value < 1 || value > maxProductCode) {
      return 'Code must be a whole number from 1 to $maxProductCode';
    }
    final profile = widget.profile;
    if (profile == null) {
      return null;
    }
    final others = (await _products.findByCode(profile, value))
        .where((p) => p.id != widget.productId);
    if (others.isEmpty) {
      return null;
    }
    return 'Code $value is used by ${others.map((p) => p.title).join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LabeledField(
          label: 'Code',
          controller: widget.controller,
          hint: _nextFree == null ? null : 'Next free: $_nextFree',
          keyboardType: TextInputType.number,
          onChanged: (_) {
            if (_error != null) {
              setState(() => _error = null);
            }
          },
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
