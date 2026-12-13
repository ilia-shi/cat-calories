import 'package:cat_calories/app/state/home_bloc.dart';
import 'package:cat_calories/app/state/home_event.dart';
import 'package:cat_calories/app/state/home_state.dart';
import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/widgets/calculator/product_code_lookup.dart';
import 'package:cat_calories/common/widgets/calculator/calorie_calculator_sheet.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/calorie_record.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/products/domain/product_repository_interface.dart';
import 'package:cat_calories_core/features/waking_periods/domain/waking_period.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs what the shared [CalorieCalculatorSheet] produces into the current
/// waking period through [HomeBloc].
class CalorieInputBottomSheetV2 extends StatefulWidget {
  final WakingPeriod wakingPeriod;
  final List<CalorieRecord> calorieItems;

  /// Defaults to the active profile's products; tests pass their own.
  final ProductsByCode? findProductsByCode;

  const CalorieInputBottomSheetV2({
    Key? key,
    required this.wakingPeriod,
    required this.calorieItems,
    this.findProductsByCode,
  }) : super(key: key);

  @override
  State<CalorieInputBottomSheetV2> createState() =>
      _CalorieInputBottomSheetV2State();
}

class _CalorieInputBottomSheetV2State extends State<CalorieInputBottomSheetV2> {
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return CalorieCalculatorSheet(
      isSubmitting: _isSubmitting,
      onQuickAddChanged: (expression) =>
          context.read<HomeBloc>().add(CaloriePreparedEvent(expression)),
      onSubmit: _submit,
      findProductsByCode: widget.findProductsByCode ?? _findProductsByCode,
    );
  }

  Future<List<Product>> _findProductsByCode(int code) async {
    final state = context.read<HomeBloc>().state;
    if (state is! HomeFetched) {
      return [];
    }
    return locator
        .get<ProductRepositoryInterface>()
        .findByCode(state.activeProfile, code);
  }

  void _submit(CalorieCalculatorResult result) {
    setState(() {
      _isSubmitting = true;
    });

    final bloc = context.read<HomeBloc>();
    final expression = result.expression;
    final product = result.product;

    if (product != null) {
      bloc.add(EatProductEvent(
        product,
        result.weightGrams!,
        widget.wakingPeriod,
        widget.calorieItems,
        (record) => _onCalorieItemCreated(record, productTitle: product.title),
      ));
      return;
    }

    if (expression != null) {
      bloc.add(
        CreatingCalorieItemEvent(
          expression,
          widget.wakingPeriod,
          widget.calorieItems,
          _onCalorieItemCreated,
        ),
      );
      return;
    }

    bloc.add(
      CreatingCalorieItemWithNutritionEvent(
        calories: result.calories,
        wakingPeriod: widget.wakingPeriod,
        calorieItems: widget.calorieItems,
        weightGrams: result.weightGrams!,
        proteinGrams: result.proteinGrams,
        fatGrams: result.fatGrams,
        carbGrams: result.carbGrams,
        callback: _onCalorieItemCreated,
      ),
    );
  }

  void _onCalorieItemCreated(CalorieRecord calorieItem, {String? productTitle}) {
    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });

    Navigator.of(context).pop();

    String message = '${calorieItem.value.toStringAsFixed(0)} kcal added';
    if (calorieItem.weightGrams != null) {
      final what = productTitle == null ? '' : ' of $productTitle';
      message = '${calorieItem.weightGrams!.toStringAsFixed(0)}g$what • $message';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
