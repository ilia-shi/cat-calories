import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/theme/theme.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/calculator/calculator_field_display.dart';
import 'package:cat_calories/common/widgets/calculator/calculator_keypad.dart';
import 'package:cat_calories/common/widgets/calculator/product_code_lookup.dart';
import 'package:cat_calories/common/widgets/scale/scale_status_row.dart';
import 'package:cat_calories/common/widgets/scale/scale_weight_controller.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mode_button.dart';

enum NutritionField {
  productCode,
  weight,
  calories,
  protein,
  fat,
  carbs,
}

extension NutritionFieldExtension on NutritionField {
  String get label {
    switch (this) {
      case NutritionField.productCode:
        return 'ID';
      case NutritionField.weight:
        return 'Weight';
      case NutritionField.calories:
        return 'Calories';
      case NutritionField.protein:
        return 'Protein';
      case NutritionField.fat:
        return 'Fat';
      case NutritionField.carbs:
        return 'Carbs';
    }
  }

  String get unit {
    switch (this) {
      case NutritionField.productCode:
        return '';
      case NutritionField.weight:
        return 'g';
      case NutritionField.calories:
        return 'kcal';
      case NutritionField.protein:
      case NutritionField.fat:
      case NutritionField.carbs:
        return 'g';
    }
  }

  String get shortLabel {
    switch (this) {
      case NutritionField.productCode:
        return '#';
      case NutritionField.weight:
        return 'W';
      case NutritionField.calories:
        return 'C';
      case NutritionField.protein:
        return 'P';
      case NutritionField.fat:
        return 'F';
      case NutritionField.carbs:
        return 'K';
    }
  }

  IconData get icon {
    switch (this) {
      case NutritionField.productCode:
        return Icons.tag;
      case NutritionField.weight:
        return Icons.scale;
      case NutritionField.calories:
        return Icons.local_fire_department;
      case NutritionField.protein:
        return Icons.fitness_center;
      case NutritionField.fat:
        return Icons.water_drop;
      case NutritionField.carbs:
        return Icons.grain;
    }
  }

  Color get color {
    switch (this) {
      case NutritionField.productCode:
        return Colors.teal;
      case NutritionField.weight:
        return Colors.blueGrey;
      case NutritionField.calories:
        return Colors.orange;
      case NutritionField.protein:
        return MacroProteinColor;
      case NutritionField.fat:
        return MacroFatColor;
      case NutritionField.carbs:
        return MacroCarbColor;
    }
  }
}

/// Input mode for the calculator
enum NutritionInputMode {
  /// User enters calories directly (weight + calories required)
  enterCalories,

  /// Calories calculated from macros (weight + protein + fat + carbs required)
  calculateFromMacros,
}

/// Keys for SharedPreferences
class _NutritionPrefsKeys {
  static const String calcMode = 'nutrition_calc_mode';
}

/// Model representing the calculated nutrition values (normalized to actual portion)
class NutritionResult {
  final double weightGrams;
  final double calories;
  final double? proteinGrams;
  final double? fatGrams;
  final double? carbGrams;

  /// The product picked by its ID, unchanged since; null for typed values.
  final Product? product;

  const NutritionResult({
    required this.weightGrams,
    required this.calories,
    this.proteinGrams,
    this.fatGrams,
    this.carbGrams,
    this.product,
  });

  @override
  String toString() {
    return 'NutritionResult(weight: $weightGrams, calories: $calories, '
        'protein: $proteinGrams, fat: $fatGrams, carbs: $carbGrams)';
  }
}

/// A calculator widget for entering nutritional information without using the keyboard.
///
/// All nutritional values (calories, protein, fat, carbs) are entered as "per 100g" values.
/// The widget calculates the actual values based on the weight entered.
class NutritionCalculatorWidget extends StatefulWidget {
  /// Callback when the user submits valid nutrition data
  final void Function(NutritionResult result) onSubmit;

  /// When provided, the calculation mode is controlled by the parent and the
  /// internal mode toggle is hidden. Mode changes are reported via
  /// [onModeChanged] instead of being managed (and persisted) internally.
  final NutritionInputMode? inputMode;

  /// Called when the user requests a mode change while [inputMode] is set.
  final void Function(NutritionInputMode mode)? onModeChanged;

  /// Label of the keypad's submit key, e.g. 'OK' or 'Save'.
  final String submitLabel;

  /// Optional initial values (per 100g, except weight which is actual grams)
  final double? initialWeight;
  final double? initialCaloriesPer100g;
  final double? initialProteinPer100g;
  final double? initialFatPer100g;
  final double? initialCarbsPer100g;

  /// Defaults to the registered scale; tests pass a fake.
  final ScaleConnectionInterface? scaleConnection;

  /// Shows the ID field, first in the `→` order, when given.
  final ProductsByCode? findProductsByCode;

  const NutritionCalculatorWidget({
    Key? key,
    required this.onSubmit,
    this.inputMode,
    this.onModeChanged,
    this.submitLabel = 'OK',
    this.initialWeight,
    this.initialCaloriesPer100g,
    this.initialProteinPer100g,
    this.initialFatPer100g,
    this.initialCarbsPer100g,
    this.scaleConnection,
    this.findProductsByCode,
  }) : super(key: key);

  @override
  State<NutritionCalculatorWidget> createState() =>
      _NutritionCalculatorWidgetState();
}

class _NutritionCalculatorWidgetState extends State<NutritionCalculatorWidget> {
  NutritionInputMode _inputMode = NutritionInputMode.enterCalories;
  NutritionField _selectedField = NutritionField.weight;
  late final Map<NutritionField, TextEditingController> _controllers;
  final Set<NutritionField> _editedFields = {};
  late final ScaleWeightController _scale;
  bool _isSubmitting = false;

  static const _per100gFields = [
    NutritionField.calories,
    NutritionField.protein,
    NutritionField.fat,
    NutritionField.carbs,
  ];
  ProductCodeLookup? _lookup;
  Product? _picked;
  String? _codeMessage;

  /// The per-100 g fields as they were before a pick filled them, restored
  /// when the typed ID stops matching.
  Map<NutritionField, String>? _beforePick;

  @override
  void initState() {
    super.initState();
    _controllers = {
      NutritionField.productCode: TextEditingController(),
      NutritionField.weight: TextEditingController(
        text: _formatInitial(widget.initialWeight),
      ),
      NutritionField.calories: TextEditingController(
        text: _formatInitial(widget.initialCaloriesPer100g),
      ),
      NutritionField.protein: TextEditingController(
        text: _formatInitial(widget.initialProteinPer100g),
      ),
      NutritionField.fat: TextEditingController(
        text: _formatInitial(widget.initialFatPer100g),
      ),
      NutritionField.carbs: TextEditingController(
        text: _formatInitial(widget.initialCarbsPer100g),
      ),
    };

    // Mark initial values as edited
    if (widget.initialWeight != null) {
      _editedFields.add(NutritionField.weight);
    }
    if (widget.initialCaloriesPer100g != null) {
      _editedFields.add(NutritionField.calories);
    }
    if (widget.initialProteinPer100g != null) {
      _editedFields.add(NutritionField.protein);
    }
    if (widget.initialFatPer100g != null) {
      _editedFields.add(NutritionField.fat);
    }
    if (widget.initialCarbsPer100g != null) {
      _editedFields.add(NutritionField.carbs);
    }

    if (widget.inputMode != null) {
      _inputMode = widget.inputMode!;
    } else {
      _loadSavedCalcMode();
    }

    final find = widget.findProductsByCode;
    if (find != null) {
      _lookup = ProductCodeLookup(find);
      _selectedField = NutritionField.productCode;
    }

    _scale = ScaleWeightController(
      connection: widget.scaleConnection,
      onWeight: _onScaleWeight,
    )..attach(takeCurrentReading: widget.initialWeight == null);
  }

  void _onScaleWeight(double grams) {
    if (!mounted) {
      return;
    }
    setState(() {
      _controllers[NutritionField.weight]!.text = grams.toStringAsFixed(1);
      _editedFields.add(NutritionField.weight);
    });
  }

  @override
  void didUpdateWidget(NutritionCalculatorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // When the parent controls the mode, keep internal state in sync.
    if (widget.inputMode != null && widget.inputMode != _inputMode) {
      setState(() {
        _inputMode = widget.inputMode!;
        if (_inputMode == NutritionInputMode.calculateFromMacros &&
            _selectedField == NutritionField.calories) {
          _selectedField = NutritionField.weight;
        }
      });
    }
  }

  /// Load the previously saved calculation mode
  Future<void> _loadSavedCalcMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_NutritionPrefsKeys.calcMode);

      if (savedMode != null && mounted) {
        setState(() {
          _inputMode = savedMode == 'fromMacros'
              ? NutritionInputMode.calculateFromMacros
              : NutritionInputMode.enterCalories;
        });
      }
    } catch (e) {
      // If loading fails, just use default
      debugPrint('Failed to load calc mode preference: $e');
    }
  }

  /// Save the selected calculation mode
  Future<void> _saveCalcMode(NutritionInputMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _NutritionPrefsKeys.calcMode,
        mode == NutritionInputMode.calculateFromMacros
            ? 'fromMacros'
            : 'enterCalories',
      );
    } catch (e) {
      debugPrint('Failed to save calc mode preference: $e');
    }
  }

  /// Update the calculation mode and persist the choice
  void _setCalcMode(NutritionInputMode mode) {
    // When controlled by the parent, delegate the change upward.
    if (widget.inputMode != null) {
      widget.onModeChanged?.call(mode);
      return;
    }
    setState(() {
      _inputMode = mode;
      // If switching to fromMacros and currently on calories field, move to weight
      if (mode == NutritionInputMode.calculateFromMacros &&
          _selectedField == NutritionField.calories) {
        _selectedField = NutritionField.weight;
      }
    });
    _saveCalcMode(mode);
  }

  @override
  void dispose() {
    _scale.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController get _currentController => _controllers[_selectedField]!;

  /// Prefilled fields are typed values, not computed ones: '150' reads better
  /// on the keypad than the '150.0' a bare toString() would leave behind.
  static String _formatInitial(double? value) {
    if (value == null) {
      return '';
    }
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);
  }

  double? _parseField(NutritionField field) {
    final text = _controllers[field]!.text.trim();
    if (text.isEmpty) {
      return null;
    }
    return double.tryParse(text);
  }

  double _calculateCaloriesFromMacros() {
    final protein = _parseField(NutritionField.protein) ?? 0;
    final fat = _parseField(NutritionField.fat) ?? 0;
    final carbs = _parseField(NutritionField.carbs) ?? 0;
    return (protein * 4) + (carbs * 4) + (fat * 9);
  }

  /// Check if the current input is valid for submission
  bool _isValidInput() {
    final weight = _parseField(NutritionField.weight);
    if (weight == null || weight <= 0) {
      return false;
    }

    if (_inputMode == NutritionInputMode.enterCalories) {
      final calories = _parseField(NutritionField.calories);
      return calories != null && calories >= 0;
    } else {
      // Calculate from macros mode - need at least one macro
      final protein = _parseField(NutritionField.protein);
      final fat = _parseField(NutritionField.fat);
      final carbs = _parseField(NutritionField.carbs);
      return (protein != null && protein >= 0) ||
          (fat != null && fat >= 0) ||
          (carbs != null && carbs >= 0);
    }
  }

  /// Get validation message for current state
  String? _getValidationMessage() {
    final weight = _parseField(NutritionField.weight);
    if (weight == null || weight <= 0) {
      return 'Weight is required';
    }

    if (_inputMode == NutritionInputMode.enterCalories) {
      final calories = _parseField(NutritionField.calories);
      if (calories == null) {
        return 'Calories per 100g is required';
      }
    } else {
      final protein = _parseField(NutritionField.protein);
      final fat = _parseField(NutritionField.fat);
      final carbs = _parseField(NutritionField.carbs);
      if (protein == null && fat == null && carbs == null) {
        return 'Enter at least one macro (P/F/C)';
      }
    }

    return null;
  }

  NutritionResult? _calculateResult() {
    final weight = _parseField(NutritionField.weight);
    if (weight == null || weight <= 0) {
      return null;
    }

    final ratio = weight / 100.0;

    double caloriesPer100g;
    if (_inputMode == NutritionInputMode.calculateFromMacros) {
      caloriesPer100g = _calculateCaloriesFromMacros();
    } else {
      caloriesPer100g = _parseField(NutritionField.calories) ?? 0;
    }

    final proteinPer100g = _parseField(NutritionField.protein);
    final fatPer100g = _parseField(NutritionField.fat);
    final carbsPer100g = _parseField(NutritionField.carbs);

    return NutritionResult(
      weightGrams: weight,
      calories: caloriesPer100g * ratio,
      proteinGrams: proteinPer100g != null ? proteinPer100g * ratio : null,
      fatGrams: fatPer100g != null ? fatPer100g * ratio : null,
      carbGrams: carbsPer100g != null ? carbsPer100g * ratio : null,
      product: _picked,
    );
  }

  void _onCodeKey(String key) {
    final controller = _controllers[NutritionField.productCode]!;
    final text = controller.text;
    setState(() {
      switch (key) {
        case 'C':
          controller.text = '';
          break;
        case '⌫':
          if (text.isNotEmpty) {
            controller.text = text.substring(0, text.length - 1);
          }
          break;
        case '→':
          _moveToNextField();
          break;
        case '.':
          break;
        default:
          if (text.length < 4) {
            controller.text = text + key;
          }
      }
    });
    if (key != '→') {
      _matchCode(controller.text);
    }
  }

  Future<void> _matchCode(String text) async {
    final match = await _lookup!.match(text);
    if (match == null || !mounted) {
      return;
    }
    setState(() {
      _codeMessage = match.message;
      final product = match.product;
      if (product == null) {
        _restoreBeforePick();
        return;
      }
      _beforePick ??= {
        for (final field in _per100gFields) field: _controllers[field]!.text,
      };
      _controllers[NutritionField.calories]!.text =
          _formatInitial(product.caloriesPer100g);
      _controllers[NutritionField.protein]!.text =
          _formatInitial(product.proteinsPer100g);
      _controllers[NutritionField.fat]!.text =
          _formatInitial(product.fatsPer100g);
      _controllers[NutritionField.carbs]!.text =
          _formatInitial(product.carbsPer100g);
      _picked = product;
    });
  }

  void _restoreBeforePick() {
    final before = _beforePick;
    if (before != null) {
      before.forEach((field, text) => _controllers[field]!.text = text);
    }
    _beforePick = null;
    _picked = null;
  }

  /// Typed values no longer match the product, so the record must not carry
  /// its link, cost or usage.
  void _unlinkProduct() {
    _lookup?.cancel();
    _controllers[NutritionField.productCode]!.text = '';
    _picked = null;
    _codeMessage = null;
    _beforePick = null;
  }

  void _onKeyPress(String key) {
    if (_selectedField == NutritionField.productCode) {
      _onCodeKey(key);
      return;
    }
    if (_selectedField == NutritionField.weight && key != '→') {
      _scale.stopFollowing();
    }
    if (key != '→' &&
        _per100gFields.contains(_selectedField) &&
        _controllers[NutritionField.productCode]!.text.isNotEmpty) {
      _unlinkProduct();
    }
    setState(() {
      _editedFields.add(_selectedField);

      final controller = _currentController;
      final currentText = controller.text;

      switch (key) {
        case 'C':
          controller.text = '';
          break;
        case '⌫':
          if (currentText.isNotEmpty) {
            controller.text = currentText.substring(0, currentText.length - 1);
          }
          break;
        case '.':
          if (!currentText.contains('.')) {
            if (currentText.isEmpty) {
              controller.text = '0.';
            } else {
              controller.text = currentText + '.';
            }
          }
          break;
        case '→':
          _moveToNextField();
          break;
        default:
          controller.text = currentText + key;
      }
    });
  }

  void _moveToNextField() {
    final fields = _getVisibleFields();
    final currentIndex = fields.indexOf(_selectedField);
    if (currentIndex < fields.length - 1) {
      setState(() {
        _selectedField = fields[currentIndex + 1];
      });
    }
  }

  List<NutritionField> _getVisibleFields() {
    if (_inputMode == NutritionInputMode.enterCalories) {
      return [
        if (_lookup != null) NutritionField.productCode,
        NutritionField.weight,
        NutritionField.calories,
        NutritionField.protein,
        NutritionField.fat,
        NutritionField.carbs,
      ];
    } else {
      return [
        if (_lookup != null) NutritionField.productCode,
        NutritionField.weight,
        NutritionField.protein,
        NutritionField.fat,
        NutritionField.carbs,
      ];
    }
  }

  Future<void> _onSubmit() async {
    if (_isSubmitting) {
      return;
    }
    if (!_isValidInput()) {
      final message = _getValidationMessage();
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red[700],
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() => _isSubmitting = true);
    final save = await _scale.weightForSave();
    if (!mounted) {
      return;
    }
    if (!save.settled) {
      setState(() => _isSubmitting = false);
      return;
    }
    if (save.grams != null) {
      _controllers[NutritionField.weight]!.text = save.grams!.toStringAsFixed(1);
    }

    final result = _calculateResult();
    if (result == null) {
      setState(() => _isSubmitting = false);
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    widget.onSubmit(result);
    if (save.fromScale) {
      final tared = await _scale.tareAfterSave();
      if (!tared) {
        messenger?.showSnackBar(
          const SnackBar(content: Text(ScaleWeightController.notTaredMessage)),
        );
      }
    }
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.inputMode == null) ...[
          _buildModeToggle(isDarkMode),
          const SizedBox(height: 8),
        ],
        _buildCurrentFieldDisplay(),
        if (_lookup != null)
          ProductCodeLine(
            code: _controllers[NutritionField.productCode]!.text,
            product: _picked,
            message: _codeMessage,
            onTap: () =>
                setState(() => _selectedField = NutritionField.productCode),
          ),
        ScaleStatusRow(controller: _scale),
        const SizedBox(height: 8),
        _buildSummaryPanel(isDarkMode),
        const SizedBox(height: 8),
        CalculatorKeypad(
          showNextField: true,
          canSubmit: _isValidInput(),
          submitLabel: widget.submitLabel,
          onKey: _onKeyPress,
          onSubmit: _onSubmit,
        ),
      ],
    );
  }

  Widget _buildModeToggle(bool isDarkMode) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: ShapeDecoration(
        color: (isDarkMode ? Colors.grey[800]! : Colors.grey[200]!)
            .withValues(alpha: CustomTheme.surfaceOpacity),
        shape: AppCard.squircleBorder(radius: 8),
      ),
      child: Row(
        children: [
          Expanded(
            child: ModeButton(
              label: 'Enter Calories',
              icon: Icons.edit,
              isSelected: _inputMode == NutritionInputMode.enterCalories,
              onTap: () => _setCalcMode(NutritionInputMode.enterCalories),
            ),
          ),
          Expanded(
            child: ModeButton(
              label: 'From Macros',
              icon: Icons.calculate,
              isSelected: _inputMode == NutritionInputMode.calculateFromMacros,
              onTap: () => _setCalcMode(NutritionInputMode.calculateFromMacros),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentFieldDisplay() {
    final controller = _currentController;
    final field = _selectedField;
    final isPerHundredGrams = _per100gFields.contains(field);
    final empty = field == NutritionField.productCode ? '—' : '0';

    return CalculatorFieldDisplay(
      icon: field.icon,
      label: field.label,
      color: field.color,
      value: controller.text.isEmpty ? empty : controller.text,
      unit: field.unit,
      labelTrailing: isPerHundredGrams
          ? Text(
              '(per 100g)',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            )
          : null,
    );
  }

  Widget _buildSummaryPanel(bool isDarkMode) {
    final result = _calculateResult();
    final weight = _parseField(NutritionField.weight);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.all(12),
      // decoration: BoxDecoration(
      //   color: isDarkMode ? Colors.grey[900] : Colors.grey[50],
      //   borderRadius: BorderRadius.circular(8),
      //   border: Border.all(
      //     color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
      //   ),
      // ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.summarize, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                'Calculated Values',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const Spacer(),
              if (weight != null && weight > 0)
                Text(
                  'for ${weight.toStringAsFixed(weight.truncateToDouble() == weight ? 0 : 1)}g portion',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _SummaryItem(
                label: 'W',
                value: result?.weightGrams,
                unit: 'g',
                color: NutritionField.weight.color,
                isSelected: _selectedField == NutritionField.weight,
                onTap: () =>
                    setState(() => _selectedField = NutritionField.weight),
              ),
              _SummaryItem(
                label: 'Cal',
                value: result?.calories,
                unit: 'kcal',
                color: NutritionField.calories.color,
                isCalculated:
                    _inputMode == NutritionInputMode.calculateFromMacros,
                isSelected: _selectedField == NutritionField.calories,
                onTap: () {
                  if (_inputMode != NutritionInputMode.enterCalories) {
                    _setCalcMode(NutritionInputMode.enterCalories);
                  }
                  setState(() => _selectedField = NutritionField.calories);
                },
              ),
              _SummaryItem(
                label: 'P',
                value: result?.proteinGrams,
                unit: 'g',
                color: NutritionField.protein.color,
                isSelected: _selectedField == NutritionField.protein,
                onTap: () =>
                    setState(() => _selectedField = NutritionField.protein),
              ),
              _SummaryItem(
                label: 'F',
                value: result?.fatGrams,
                unit: 'g',
                color: NutritionField.fat.color,
                isSelected: _selectedField == NutritionField.fat,
                onTap: () =>
                    setState(() => _selectedField = NutritionField.fat),
              ),
              _SummaryItem(
                label: 'C',
                value: result?.carbGrams,
                unit: 'g',
                color: NutritionField.carbs.color,
                isSelected: _selectedField == NutritionField.carbs,
                onTap: () =>
                    setState(() => _selectedField = NutritionField.carbs),
              ),
            ],
          ),
        ],
      ),
    );
  }

}

class _SummaryItem extends StatelessWidget {
  final String label;
  final double? value;
  final String unit;
  final Color color;
  final bool isCalculated;
  final bool isSelected;
  final VoidCallback? onTap;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    this.isCalculated = false,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = value != null
        ? value!.toStringAsFixed(value!.truncateToDouble() == value ? 0 : 1)
        : '-';

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: ShapeDecoration(
            color:
                isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
            shape: AppCard.squircleBorder(
              radius: 8,
              side: BorderSide(
                color: isSelected ? color : Colors.transparent,
                width: 1.5,
              ),
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (isCalculated)
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 10,
                        color: color,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                displayValue,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: value != null ? null : Colors.grey[500],
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

