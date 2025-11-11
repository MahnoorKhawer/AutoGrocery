import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:string_similarity/string_similarity.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'dart:math' as math;


class AiPricePredictionService {
  static final AiPricePredictionService _instance = AiPricePredictionService._internal();
  factory AiPricePredictionService() => _instance;
  AiPricePredictionService._internal();

  Interpreter? _interpreter;
  Map<String, dynamic>? _mappings;
  Map<String, Map<String, dynamic>>? _itemDatabase;
  bool _isInitialized = false;

  // Price scaling factors - CRITICAL FIX
  static const double PRICE_SCALE_MIN = 50.0;   // Minimum realistic price in PKR
  static const double PRICE_SCALE_MAX = 2000.0; // Maximum realistic price in PKR
  static const double MODEL_OUTPUT_SCALE = 100.0; // Scale factor for model output

  // Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      Debug.printLog("🤖 Initializing AI Price Prediction Service...");

      // Load mappings
      final mappingsData = await rootBundle.loadString('assets/ml/mappings_islamabad.json');
      _mappings = json.decode(mappingsData);
      Debug.printLog("✅ Loaded mappings with ${_mappings!['item_list'].length} items");

      // Load and process item database with units and categories
      await _loadItemDatabase();

      // Load TensorFlow Lite model
      final modelData = await rootBundle.load('assets/ml/grocery_price_model_islamabad.tflite');
      _interpreter = Interpreter.fromBuffer(modelData.buffer.asUint8List());
      Debug.printLog("✅ TensorFlow Lite model loaded successfully");

      _isInitialized = true;
      Debug.printLog("🚀 AI Price Prediction Service initialized successfully");

    } catch (e) {
      Debug.printLog("❌ Failed to initialize AI service: $e");
      rethrow;
    }
  }

  // Load item database with proper unit and category information
  Future<void> _loadItemDatabase() async {
    try {
      final csvData = await rootBundle.loadString('assets/ml/pakistan_islamabad_300.csv');
      final lines = csvData.trim().split('\n');

      _itemDatabase = {};

      // Skip header line
      for (int i = 1; i < lines.length; i++) {
        final values = lines[i].split(',');
        if (values.length >= 4) {
          final itemName = values[1].trim();
          final unit = values[2].trim();
          final price = double.tryParse(values[3].trim()) ?? 0.0;

          _itemDatabase![itemName.toLowerCase()] = {
            'name': itemName,
            'unit': unit,
            'price': price,
            'category': _inferCategory(itemName),
            'compatibleUnits': _getCompatibleUnits(unit),
          };
        }
      }

      Debug.printLog("✅ Loaded item database with ${_itemDatabase!.length} items");
    } catch (e) {
      Debug.printLog("❌ Error loading item database: $e");
      _itemDatabase = {};
    }
  }

  // FIXED: Predict price with proper scaling
  Future<PricePredictionResult?> predictPrice(String itemName, {String category = '', String quantity = '1 kg'}) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_interpreter == null || _mappings == null || _itemDatabase == null) {
      Debug.printLog("❌ AI service not properly initialized");
      return null;
    }

    try {
      Debug.printLog("🔍 Predicting price for: $itemName (qty: $quantity)");

      // Validate and find the best matching item
      final validationResult = _validateAndFindItem(itemName, category, quantity);
      if (validationResult == null) {
        return null;
      }

      // Try to get price from database first (fallback method)
      final databasePrice = _getPriceFromDatabase(validationResult.matchedItem, quantity);
      if (databasePrice != null) {
        Debug.printLog("💰 Using database price: PKR ${databasePrice.toStringAsFixed(2)}");

        return PricePredictionResult(
          predictedPrice: databasePrice,
          matchedItem: validationResult.matchedItem,
          baseUnit: validationResult.baseUnit,
          suggestedCategory: validationResult.suggestedCategory,
          isValidQuantity: validationResult.isValidQuantity,
          quantityWarning: validationResult.quantityWarning,
        );
      }

      // Prepare input features for ML model
      final inputFeatures = _prepareInputFeatures(validationResult.matchedItem, 'islamabad');
      if (inputFeatures == null) {
        Debug.printLog("❌ Failed to prepare input features");
        return null;
      }

      // Run inference
      final basePrediction = await _runInference(inputFeatures);
      if (basePrediction == null) {
        Debug.printLog("❌ Inference failed");
        return null;
      }

      // CRITICAL FIX: Scale the model output to realistic PKR values
      final scaledPrice = _scaleModelOutput(basePrediction, validationResult.matchedItem);

      // Apply accurate quantity adjustment
      final adjustedPrice = _calculateAccuratePrice(
        scaledPrice,
        validationResult.baseUnit,
        quantity,
        validationResult.matchedItem,
      );

      Debug.printLog("💰 Final predicted price: PKR ${adjustedPrice.toStringAsFixed(2)}");

      return PricePredictionResult(
        predictedPrice: adjustedPrice,
        matchedItem: validationResult.matchedItem,
        baseUnit: validationResult.baseUnit,
        suggestedCategory: validationResult.suggestedCategory,
        isValidQuantity: validationResult.isValidQuantity,
        quantityWarning: validationResult.quantityWarning,
      );

    } catch (e) {
      Debug.printLog("❌ Error predicting price: $e");
      return null;
    }
  }

  // NEW: Get price directly from database as fallback
  double? _getPriceFromDatabase(String matchedItem, String quantity) {
    try {
      final itemData = _itemDatabase![matchedItem.toLowerCase()];
      if (itemData != null) {
        final basePrice = itemData['price'] as double;
        final baseUnit = itemData['unit'] as String;

        if (basePrice > 0) {
          return _calculateAccuratePrice(basePrice, baseUnit, quantity, matchedItem);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // CRITICAL FIX: Scale model output to realistic PKR values
  double _scaleModelOutput(double modelOutput, String itemName) {
    Debug.printLog("🔢 Raw model output: $modelOutput");

    // Method 1: If model output is very small (0-2), it's likely normalized
    if (modelOutput < 10.0) {
      double scaledPrice = modelOutput * MODEL_OUTPUT_SCALE;
      Debug.printLog("📈 Scaled by factor: $scaledPrice");

      // Apply category-specific scaling
      final category = _inferCategory(itemName);
      scaledPrice = _applyCategoryScaling(scaledPrice, category, itemName);

      // Ensure minimum realistic price
      scaledPrice = math.max(scaledPrice, PRICE_SCALE_MIN);

      return scaledPrice;
    }

    // Method 2: If model output is reasonable, apply minimal scaling
    double scaledPrice = modelOutput;

    // Apply category-specific adjustments
    final category = _inferCategory(itemName);
    scaledPrice = _applyCategoryScaling(scaledPrice, category, itemName);

    // Clamp to realistic range
    scaledPrice = math.max(PRICE_SCALE_MIN, math.min(PRICE_SCALE_MAX, scaledPrice));

    Debug.printLog("🎯 Final scaled price: $scaledPrice");
    return scaledPrice;
  }

  // NEW: Apply category-specific price scaling
  double _applyCategoryScaling(double basePrice, String category, String itemName) {
    final item = itemName.toLowerCase();

    // Premium brands get higher prices
    if (item.contains('milkpak') || item.contains('olpers') || item.contains('haleeb')) {
      return basePrice * 1.2; // 20% premium for branded milk
    }

    if (item.contains('surf excel') || item.contains('ariel')) {
      return basePrice * 1.3; // 30% premium for premium detergents
    }

    // Category-based scaling
    switch (category.toLowerCase()) {
      case 'dairy':
        return math.max(basePrice, 80.0); // Minimum PKR 80 for dairy
      case 'meat':
        return math.max(basePrice, 400.0); // Minimum PKR 400 for meat
      case 'oils':
        return math.max(basePrice, 200.0); // Minimum PKR 200 for oils
      case 'household':
      case 'personal':
        return math.max(basePrice, 100.0); // Minimum PKR 100 for household items
      case 'snacks':
        return math.max(basePrice, 50.0); // Minimum PKR 50 for snacks
      case 'grains':
        return math.max(basePrice, 100.0); // Minimum PKR 100 for grains
      default:
        return math.max(basePrice, 60.0); // Minimum PKR 60 for everything else
    }
  }

  // IMPROVED: Advanced similarity calculation with better brand matching
  double _calculateAdvancedSimilarity(String input, String candidate) {
    // Exact match
    if (input == candidate) return 1.0;

    // Brand-specific matching for milk products
    if (input.contains('milk') && candidate.contains('milk')) {
      final inputWords = input.split(' ');
      final candidateWords = candidate.split(' ');

      // Look for brand match
      for (final inputWord in inputWords) {
        for (final candidateWord in candidateWords) {
          if (inputWord.length > 3 && candidateWord.length > 3) {
            final similarity = inputWord.similarityTo(candidateWord);
            if (similarity > 0.8) {
              Debug.printLog("🎯 Brand match: $input -> $candidate");
              return 0.95; // High confidence for brand matches
            }
          }
        }
      }
    }

    // Contains match
    if (candidate.contains(input) || input.contains(candidate)) return 0.9;

    // String similarity
    double stringSim = input.similarityTo(candidate);

    // Word-level similarity
    final inputWords = input.split(' ');
    final candidateWords = candidate.split(' ');
    double wordSim = 0.0;

    for (final inputWord in inputWords) {
      for (final candidateWord in candidateWords) {
        if (inputWord.length > 2 && candidateWord.length > 2) {
          double sim = inputWord.similarityTo(candidateWord);
          if (sim > wordSim) wordSim = sim;
        }
      }
    }

    // Brand/variant matching
    for (final inputWord in inputWords) {
      if (candidate.toLowerCase().contains(inputWord) && inputWord.length > 3) {
        wordSim = math.max(wordSim, 0.8);
      }
    }

    return math.max(stringSim, wordSim);
  }

  // Rest of your existing methods with minor improvements...

  ItemValidationResult? _validateAndFindItem(String itemName, String category, String quantity) {
    final cleanItemName = itemName.toLowerCase().trim();

    String? bestMatch;
    double bestSimilarity = 0.0;

    for (final entry in _itemDatabase!.entries) {
      final itemKey = entry.key;
      final itemData = entry.value;

      double similarity = _calculateAdvancedSimilarity(cleanItemName, itemKey);

      if (similarity > bestSimilarity && similarity > 0.3) {
        bestSimilarity = similarity;
        bestMatch = itemData['name'];
      }
    }

    if (bestMatch == null) {
      Debug.printLog("❌ No matching item found for: $itemName");
      return null;
    }

    final matchedData = _itemDatabase![bestMatch.toLowerCase()]!;
    final baseUnit = matchedData['unit'];
    final inferredCategory = matchedData['category'];
    final compatibleUnits = matchedData['compatibleUnits'] as List<String>;

    final quantityValidation = _validateQuantityUnit(quantity, compatibleUnits, bestMatch);

    final finalCategory = _shouldUseInferredCategory(category, inferredCategory)
        ? inferredCategory
        : category;

    Debug.printLog("✅ Match: $bestMatch, Unit: $baseUnit, Category: $finalCategory");

    return ItemValidationResult(
      matchedItem: bestMatch,
      baseUnit: baseUnit,
      suggestedCategory: finalCategory,
      isValidQuantity: quantityValidation.isValid,
      quantityWarning: quantityValidation.warning,
    );
  }

  QuantityValidation _validateQuantityUnit(String quantity, List<String> compatibleUnits, String itemName) {
    final qtyLower = quantity.toLowerCase();

    String detectedUnit = '';
    if (qtyLower.contains('kg')) detectedUnit = 'kg';
    else if (qtyLower.contains('gram') || qtyLower.contains('g')) detectedUnit = 'g';
    else if (qtyLower.contains('liter') || qtyLower.contains('l')) detectedUnit = 'liter';
    else if (qtyLower.contains('dozen')) detectedUnit = 'dozen';
    else if (qtyLower.contains('piece') || qtyLower.contains('pcs')) detectedUnit = 'piece';
    else if (qtyLower.contains('pack')) detectedUnit = 'pack';
    else if (qtyLower.contains('bottle')) detectedUnit = 'bottle';
    else if (qtyLower.contains('tube')) detectedUnit = 'tube';

    bool isValid = compatibleUnits.contains(detectedUnit) ||
        _areUnitsCompatible(detectedUnit, compatibleUnits);

    String? warning;
    if (!isValid && detectedUnit.isNotEmpty) {
      warning = "⚠️ $itemName is typically sold in ${compatibleUnits.join('/')} not $detectedUnit";
    }

    return QuantityValidation(isValid: isValid, warning: warning);
  }

  bool _areUnitsCompatible(String detectedUnit, List<String> compatibleUnits) {
    if ((detectedUnit == 'g' && compatibleUnits.contains('kg')) ||
        (detectedUnit == 'kg' && compatibleUnits.contains('g'))) {
      return true;
    }

    if ((detectedUnit == 'ml' && compatibleUnits.contains('liter')) ||
        (detectedUnit == 'liter' && compatibleUnits.contains('ml'))) {
      return true;
    }

    if ((detectedUnit == 'piece' && compatibleUnits.contains('dozen')) ||
        (detectedUnit == 'dozen' && compatibleUnits.contains('piece'))) {
      return true;
    }

    return false;
  }

  bool _shouldUseInferredCategory(String userCategory, String inferredCategory) {
    if (userCategory.isEmpty) return true;

    final incompatiblePairs = {
      'dairy': ['meat', 'vegetable', 'fruit', 'snacks'],
      'meat': ['dairy', 'vegetable', 'fruit', 'grains'],
      'vegetable': ['meat', 'dairy', 'snacks'],
      'fruit': ['meat', 'dairy', 'household'],
      'household': ['food', 'dairy', 'meat', 'vegetable', 'fruit'],
      'personal': ['food', 'dairy', 'meat', 'vegetable', 'fruit'],
    };

    final userCat = userCategory.toLowerCase();
    final inferredCat = inferredCategory.toLowerCase();

    if (incompatiblePairs[inferredCat]?.contains(userCat) == true) {
      Debug.printLog("🔄 Overriding incompatible category: $userCategory -> $inferredCategory");
      return true;
    }

    return false;
  }

  double _calculateAccuratePrice(double basePrice, String baseUnit, String quantity, String itemName) {
    final numericRegex = RegExp(r'(\d+(?:\.\d+)?)');
    final match = numericRegex.firstMatch(quantity.toLowerCase());

    if (match == null) return basePrice;

    final quantityValue = double.tryParse(match.group(1)!) ?? 1.0;
    final qtyLower = quantity.toLowerCase();

    Debug.printLog("📏 Base: $basePrice PKR per $baseUnit, converting for $quantity");

    // Weight conversions
    if (baseUnit == 'kg') {
      if (qtyLower.contains('g') && !qtyLower.contains('kg')) {
        return basePrice * (quantityValue / 1000);
      } else if (qtyLower.contains('kg')) {
        return basePrice * quantityValue;
      }
    }

    // Volume conversions
    if (baseUnit == 'liter') {
      if (qtyLower.contains('ml')) {
        return basePrice * (quantityValue / 1000);
      } else if (qtyLower.contains('liter') || qtyLower.contains('l')) {
        return basePrice * quantityValue;
      }
    }

    // Count conversions
    if (baseUnit == 'dozen') {
      if (qtyLower.contains('piece') || qtyLower.contains('pcs')) {
        return basePrice * (quantityValue / 12);
      } else if (qtyLower.contains('dozen')) {
        return basePrice * quantityValue;
      }
    }

    if (['pack', 'bottle', 'tube', 'jar', 'piece'].contains(baseUnit)) {
      return basePrice * quantityValue;
    }

    return basePrice * quantityValue;
  }

  List<String> _getCompatibleUnits(String baseUnit) {
    switch (baseUnit.toLowerCase()) {
      case 'kg':
        return ['kg', 'g'];
      case 'liter':
        return ['liter', 'ml'];
      case 'dozen':
        return ['dozen', 'piece'];
      case 'pack':
        return ['pack', 'piece'];
      case 'bottle':
        return ['bottle', 'piece'];
      case 'tube':
        return ['tube', 'piece'];
      case 'jar':
        return ['jar', 'piece'];
      default:
        return [baseUnit];
    }
  }

  String _inferCategory(String itemName) {
    final item = itemName.toLowerCase();

    if (item.contains('milk') || item.contains('yogurt') || item.contains('cheese') ||
        item.contains('butter') || item.contains('paneer')) return 'dairy';

    if (item.contains('chicken') || item.contains('mutton') || item.contains('beef') ||
        item.contains('meat')) return 'meat';

    if (item.contains('rice') || item.contains('atta') || item.contains('flour') ||
        item.contains('wheat') || item.contains('semolina') || item.contains('sooji')) return 'grains';

    if (item.contains('oil') || item.contains('ghee')) return 'oils';

    if (item.contains('onion') || item.contains('potato') || item.contains('tomato') ||
        item.contains('carrot') || item.contains('cucumber') || item.contains('capsicum') ||
        item.contains('spinach') || item.contains('garlic') || item.contains('ginger')) return 'vegetable';

    if (item.contains('apple') || item.contains('banana') || item.contains('orange') ||
        item.contains('mango') || item.contains('grapes')) return 'fruit';

    if (item.contains('tea') || item.contains('coffee')) return 'beverage';

    if (item.contains('soap') || item.contains('shampoo') || item.contains('toothpaste')) return 'personal';

    if (item.contains('detergent') || item.contains('cleaner') || item.contains('bleach')) return 'household';

    if (item.contains('lays') || item.contains('chips') || item.contains('chocolate') ||
        item.contains('biscuit') || item.contains('freans')) return 'snacks';

    if (item.contains('bread') || item.contains('paratha')) return 'bakery';

    return 'miscellaneous';
  }

  String getAutoSuggestedCategory(String itemName) {
    if (itemName.isEmpty) return '';
    return _inferCategory(itemName);
  }

  List<String> getValidQuantityOptions(String itemName) {
    if (_itemDatabase == null || itemName.isEmpty) return [];

    final cleanName = itemName.toLowerCase().trim();
    String? matchedItem;

    for (final entry in _itemDatabase!.entries) {
      if (entry.key.contains(cleanName) || cleanName.contains(entry.key)) {
        matchedItem = entry.value['name'];
        break;
      }
    }

    if (matchedItem == null) return [];

    final itemData = _itemDatabase![matchedItem.toLowerCase()];
    if (itemData == null) return [];

    final compatibleUnits = itemData['compatibleUnits'] as List<String>;

    List<String> options = [];

    for (final unit in compatibleUnits) {
      switch (unit) {
        case 'kg':
          options.addAll(['1 kg', '2 kg', '5 kg', '500g', '250g']);
          break;
        case 'liter':
          options.addAll(['1 liter', '2 liter', '500ml', '250ml']);
          break;
        case 'dozen':
          options.addAll(['1 dozen', '2 dozen', '6 pieces', '12 pieces']);
          break;
        case 'pack':
          options.addAll(['1 pack', '2 pack', '3 pack']);
          break;
        case 'piece':
          options.addAll(['1 piece', '2 piece', '3 piece']);
          break;
        default:
          options.addAll(['1 $unit', '2 $unit']);
      }
    }

    return options.toSet().toList();
  }

  List<double>? _prepareInputFeatures(String itemName, String city) {
    try {
      final inputOrder = List<String>.from(_mappings!['input_order']);
      final features = List<double>.filled(inputOrder.length, 0.0);

      final itemKey = 'item_$itemName';
      final itemIndex = inputOrder.indexOf(itemKey);
      if (itemIndex != -1) {
        features[itemIndex] = 1.0;
      } else {
        Debug.printLog("❌ Item not found in input order: $itemKey");
        return null;
      }

      final cityKey = 'city_$city';
      final cityIndex = inputOrder.indexOf(cityKey);
      if (cityIndex != -1) {
        features[cityIndex] = 1.0;
      }

      return features;
    } catch (e) {
      Debug.printLog("❌ Error preparing input features: $e");
      return null;
    }
  }

  Future<double?> _runInference(List<double> inputFeatures) async {
    try {
      final input = [inputFeatures];
      final output = [List<double>.filled(1, 0.0)];
      _interpreter!.run(input, output);
      return output[0][0] > 0 ? output[0][0] : null;
    } catch (e) {
      Debug.printLog("❌ Inference error: $e");
      return null;
    }
  }

  List<String> getAvailableItems() {
    if (_mappings == null) return [];
    return List<String>.from(_mappings!['item_list']);
  }

  List<String> getSuggestions(String partialName, {int limit = 5}) {
    if (_itemDatabase == null || partialName.isEmpty) return [];

    final suggestions = <String>[];
    final cleanInput = partialName.toLowerCase().trim();

    for (final entry in _itemDatabase!.entries) {
      final itemName = entry.value['name'] as String;

      if (itemName.toLowerCase().startsWith(cleanInput)) {
        suggestions.add(itemName);
      } else if (itemName.toLowerCase().contains(cleanInput)) {
        suggestions.add(itemName);
      }

      if (suggestions.length >= limit) break;
    }

    return suggestions;
  }

  bool get isReady => _isInitialized && _interpreter != null && _mappings != null && _itemDatabase != null;

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _mappings = null;
    _itemDatabase = null;
    _isInitialized = false;
  }
}

// Data classes remain the same
class PricePredictionResult {
  final double predictedPrice;
  final String matchedItem;
  final String baseUnit;
  final String suggestedCategory;
  final bool isValidQuantity;
  final String? quantityWarning;

  PricePredictionResult({
    required this.predictedPrice,
    required this.matchedItem,
    required this.baseUnit,
    required this.suggestedCategory,
    required this.isValidQuantity,
    this.quantityWarning,
  });
}

class ItemValidationResult {
  final String matchedItem;
  final String baseUnit;
  final String suggestedCategory;
  final bool isValidQuantity;
  final String? quantityWarning;

  ItemValidationResult({
    required this.matchedItem,
    required this.baseUnit,
    required this.suggestedCategory,
    required this.isValidQuantity,
    this.quantityWarning,
  });
}

class QuantityValidation {
  final bool isValid;
  final String? warning;

  QuantityValidation({required this.isValid, this.warning});
}

extension StringSimilarityExtension on String {
  double similarityTo(String other) {
    return StringSimilarity.compareTwoStrings(this, other);
  }
}

