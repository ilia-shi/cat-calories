import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:flutter/material.dart';

/// Every product of the active profile with this code.
typedef ProductsByCode = Future<List<Product>> Function(int code);

/// The outcome of a code: a picked product, or a [message] saying why none.
class ProductCodeMatch {
  final Product? product;
  final String? message;

  const ProductCodeMatch({this.product, this.message});
}

/// Matches the calculator's ID field against product codes as the user types.
class ProductCodeLookup {
  final ProductsByCode find;
  int _request = 0;

  ProductCodeLookup(this.find);

  /// Null when a later keystroke has superseded this one, since lookups can
  /// finish out of order.
  Future<ProductCodeMatch?> match(String text) async {
    final request = ++_request;
    final code = int.tryParse(text.trim());
    if (code == null) {
      return const ProductCodeMatch();
    }
    final found = await find(code);
    if (request != _request) {
      return null;
    }
    if (found.isEmpty) {
      return ProductCodeMatch(message: 'No product #$code');
    }
    if (found.length > 1) {
      final titles = found.map((p) => p.title).join(', ');
      return ProductCodeMatch(
        message: '#$code: $titles — change one of the codes',
      );
    }
    return ProductCodeMatch(product: found.single);
  }

  /// Drops any lookup still in flight.
  void cancel() => _request++;
}

/// The line under the calculator display naming the product picked by ID, or
/// why none is; tapping it selects the ID field.
class ProductCodeLine extends StatelessWidget {
  final String code;
  final Product? product;
  final String? message;
  final VoidCallback onTap;

  const ProductCodeLine({
    super.key,
    required this.code,
    required this.product,
    required this.message,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final picked = product;
    final String text;
    Color? color;
    if (picked != null) {
      text = picked.title;
    } else if (message != null) {
      text = message!;
      color = appColors.tintedText(Colors.orange);
    } else {
      text = code.isEmpty ? 'Pick a product by its ID' : '';
      color = Colors.grey[600];
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Icon(Icons.tag, size: 16, color: color ?? Colors.teal),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                code.isEmpty ? text : '#$code  $text',
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: picked != null ? FontWeight.w600 : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
