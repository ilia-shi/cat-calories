final class Product {
  String? id;
  String title;
  String? description;
  int usesCount;
  DateTime createdAt;
  DateTime updatedAt;
  String profileId;
  String? barcode;
  int sortOrder;

  /// Nutritional values per 100g
  double? caloriesPer100g;
  double? proteinsPer100g;
  double? fatsPer100g;
  double? carbsPer100g;

  /// Optional package weight in grams for "eat entire package" feature
  double? packageWeightGrams;

  /// Price of one package in [priceCurrency] — "the price I currently pay",
  /// entered once per product. Cost math needs [packageWeightGrams] too.
  double? pricePerPackage;

  /// ISO 4217 code; prefilled from the profile default, never typed by hand.
  String? priceCurrency;

  /// When the price was last changed, so stale prices can be flagged.
  DateTime? priceUpdatedAt;

  /// Category UUID for custom product categorization
  String? categoryId;

  /// Last used timestamp for sorting by recency
  DateTime? lastUsedAt;

  /// Short number (1–9999) the user types to pick the product on a keypad.
  /// Unique per profile, checked by the form rather than by the database:
  /// two devices editing offline can still end up with the same code.
  int? code;

  Product({
    required this.id,
    required this.title,
    required this.description,
    required this.usesCount,
    required this.createdAt,
    required this.updatedAt,
    required this.profileId,
    required this.barcode,
    required this.sortOrder,
    this.caloriesPer100g,
    this.proteinsPer100g,
    this.fatsPer100g,
    this.carbsPer100g,
    this.packageWeightGrams,
    this.categoryId,
    this.lastUsedAt,
    this.pricePerPackage,
    this.priceCurrency,
    this.priceUpdatedAt,
    this.code,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id']?.toString(),
    title: json['title'] ?? '',
    description: json['description']?.toString(),
    usesCount: _parseInt(json['uses_count']) ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
        _parseInt(json['created_at']) ?? 0),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
        _parseInt(json['updated_at']) ?? 0),
    profileId: json['profile_id']?.toString() ?? '',
    barcode: json['barcode']?.toString(),
    sortOrder: _parseInt(json['sort_order']) ?? 0,
    // Support both old field names (for migration) and new field names
    caloriesPer100g: _parseDouble(json['calories_per_100g']) ??
        _parseDouble(json['calorie_content']),
    proteinsPer100g: _parseDouble(json['proteins_per_100g']) ??
        _parseDouble(json['proteins']),
    fatsPer100g: _parseDouble(json['fats_per_100g']) ??
        _parseDouble(json['fats']),
    carbsPer100g: _parseDouble(json['carbs_per_100g']) ??
        _parseDouble(json['carbohydrates']),
    packageWeightGrams: _parseDouble(json['package_weight_grams']),
    categoryId: json['category_id']?.toString(),
    lastUsedAt: json['last_used_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(
        _parseInt(json['last_used_at']) ?? 0)
        : null,
    pricePerPackage: _parseDouble(json['price_per_package']),
    priceCurrency: json['price_currency']?.toString(),
    priceUpdatedAt: json['price_updated_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(
        _parseInt(json['price_updated_at']) ?? 0)
        : null,
    code: _parseInt(json['code']),
  );

  /// Helper to parse int from various types
  static int? _parseInt(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    if (value is String) {
      return int.tryParse(value);
    }
    if (value is double) {
      return value.toInt();
    }

    return null;
  }

  /// Helper to parse double from various types
  static double? _parseDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is double) {
      return value;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }

    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'uses_count': usesCount,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'profile_id': profileId,
    'barcode': barcode,
    'sort_order': sortOrder,
    'calories_per_100g': caloriesPer100g,
    'proteins_per_100g': proteinsPer100g,
    'fats_per_100g': fatsPer100g,
    'carbs_per_100g': carbsPer100g,
    'package_weight_grams': packageWeightGrams,
    'category_id': categoryId,
    'last_used_at': lastUsedAt?.millisecondsSinceEpoch,
    'price_per_package': pricePerPackage,
    'price_currency': priceCurrency,
    'price_updated_at': priceUpdatedAt?.millisecondsSinceEpoch,
    'code': code,
  };

  /// Calculate calories for a given weight in grams
  double? calculateCalories(double weightGrams) {
    if (caloriesPer100g == null) {
      return null;
    }

    return (caloriesPer100g! / 100) * weightGrams;
  }

  /// Calculate protein for a given weight in grams
  double? calculateProtein(double weightGrams) {
    if (proteinsPer100g == null) {
      return null;
    }
    return (proteinsPer100g! / 100) * weightGrams;
  }

  /// Calculate fat for a given weight in grams
  double? calculateFat(double weightGrams) {
    if (fatsPer100g == null) {
      return null;
    }
    return (fatsPer100g! / 100) * weightGrams;
  }

  /// Calculate carbs for a given weight in grams
  double? calculateCarbs(double weightGrams) {
    if (carbsPer100g == null) {
      return null;
    }
    return (carbsPer100g! / 100) * weightGrams;
  }

  /// Check if the product has nutritional information
  bool get hasNutrition => caloriesPer100g != null;

  /// Check if the product has full macro information
  bool get hasFullMacros =>
      proteinsPer100g != null && fatsPer100g != null && carbsPer100g != null;

  /// Check if the product has package weight defined
  bool get hasPackageWeight =>
      packageWeightGrams != null && packageWeightGrams! > 0;

  /// Cost math needs both the package price and the package weight.
  bool get hasPrice => pricePerPackage != null && hasPackageWeight;

  /// Calculate cost for a given weight in grams (in [priceCurrency])
  double? calculateCost(double weightGrams) {
    if (!hasPrice) {
      return null;
    }

    return pricePerPackage! / packageWeightGrams! * weightGrams;
  }

  Product copyWith({
    String? id,
    String? title,
    String? description,
    int? usesCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? profileId,
    String? barcode,
    int? sortOrder,
    double? caloriesPer100g,
    double? proteinsPer100g,
    double? fatsPer100g,
    double? carbsPer100g,
    double? packageWeightGrams,
    String? categoryId,
    DateTime? lastUsedAt,
    double? pricePerPackage,
    String? priceCurrency,
    DateTime? priceUpdatedAt,
    int? code,
  }) {
    return Product(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      usesCount: usesCount ?? this.usesCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profileId: profileId ?? this.profileId,
      barcode: barcode ?? this.barcode,
      sortOrder: sortOrder ?? this.sortOrder,
      caloriesPer100g: caloriesPer100g ?? this.caloriesPer100g,
      proteinsPer100g: proteinsPer100g ?? this.proteinsPer100g,
      fatsPer100g: fatsPer100g ?? this.fatsPer100g,
      carbsPer100g: carbsPer100g ?? this.carbsPer100g,
      packageWeightGrams: packageWeightGrams ?? this.packageWeightGrams,
      categoryId: categoryId ?? this.categoryId,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      pricePerPackage: pricePerPackage ?? this.pricePerPackage,
      priceCurrency: priceCurrency ?? this.priceCurrency,
      priceUpdatedAt: priceUpdatedAt ?? this.priceUpdatedAt,
      code: code ?? this.code,
    );
  }
}