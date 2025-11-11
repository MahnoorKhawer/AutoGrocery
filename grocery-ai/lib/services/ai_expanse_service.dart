// lib/services/ai_expense_service.dart

import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// AI-powered expense prediction service using LSTM neural network
/// Uses transfer learning approach for personalized predictions
class AiExpenseService {
  static final AiExpenseService _instance = AiExpenseService._internal();
  factory AiExpenseService() => _instance;
  AiExpenseService._internal();

  Interpreter? _interpreter;
  Map<String, dynamic>? _normParams;
  bool _isInitialized = false;

  // Model configuration
  static const int SEQUENCE_LENGTH = 3; // Uses last 3 months
  static const int MIN_MONTHS_REQUIRED = 3; // Minimum data needed

  /// Initialize the AI expense prediction service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      Debug.printLog("🤖 Initializing AI Expense Prediction Service...");

      // Load normalization parameters
      final normData = await rootBundle.loadString(
        'assets/ml/normalization_params.json',
      );
      _normParams = json.decode(normData);
      Debug.printLog(
        "✅ Loaded normalization params: min=${_normParams!['min']}, max=${_normParams!['max']}",
      );

      // Load TensorFlow Lite model
      final modelData = await rootBundle.load(
        'assets/ml/base_expense_model.tflite',
      );
      _interpreter = Interpreter.fromBuffer(modelData.buffer.asUint8List());
      Debug.printLog("✅ LSTM model loaded successfully");

      _isInitialized = true;
      Debug.printLog("🚀 AI Expense Service initialized successfully");
    } catch (e) {
      Debug.printLog("❌ Failed to initialize AI Expense Service: $e");
      rethrow;
    }
  }

  /// Check if service is ready
  bool get isReady => _isInitialized && _interpreter != null && _normParams != null;

  /// Predict next month's expense based on last 3 months
  ///
  /// Parameters:
  /// - spendingHistory: List of last 3 months spending (oldest to newest)
  ///
  /// Returns:
  /// - Predicted expense for next month in PKR
  Future<double?> predictExpense(List<double> spendingHistory) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (!isReady) {
      Debug.printLog("❌ AI Expense Service not properly initialized");
      return null;
    }

    if (spendingHistory.length < SEQUENCE_LENGTH) {
      Debug.printLog(
        "⚠️ Insufficient data: need $SEQUENCE_LENGTH months, got ${spendingHistory.length}",
      );
      return null;
    }

    try {
      Debug.printLog(
        "🔮 Predicting expense from history: ${spendingHistory.map((e) => e.toStringAsFixed(0)).join(', ')} PKR",
      );

      // Take only last 3 months if more provided
      final inputData = spendingHistory.length > SEQUENCE_LENGTH
          ? spendingHistory.sublist(
        spendingHistory.length - SEQUENCE_LENGTH,
      )
          : spendingHistory;

      // Normalize input data
      final normalizedInput = _normalizeData(inputData);
      Debug.printLog("📊 Normalized input: ${normalizedInput.map((e) => e.toStringAsFixed(4)).join(', ')}");

      // Reshape for LSTM: [1, 3, 1] (batch_size=1, timesteps=3, features=1)
      final input = [
        [
          [normalizedInput[0]],
          [normalizedInput[1]],
          [normalizedInput[2]],
        ]
      ];

      // Run inference
      final output = List.generate(1, (_) => List.filled(1, 0.0));
      _interpreter!.run(input, output);

      final normalizedPrediction = output[0][0];
      Debug.printLog("🔢 Normalized prediction: ${normalizedPrediction.toStringAsFixed(6)}");

      // Denormalize to get actual PKR value
      final prediction = _denormalizeData(normalizedPrediction);
      Debug.printLog("💰 Final prediction: PKR ${prediction.toStringAsFixed(0)}");

      return prediction;
    } catch (e) {
      Debug.printLog("❌ Error predicting expense: $e");
      return null;
    }
  }

  /// Normalize data using min-max scaling
  List<double> _normalizeData(List<double> data) {
    final min = _normParams!['min'] as double;
    final max = _normParams!['max'] as double;

    return data.map((value) {
      return (value - min) / (max - min);
    }).toList();
  }

  /// Denormalize prediction back to PKR
  double _denormalizeData(double normalizedValue) {
    final min = _normParams!['min'] as double;
    final max = _normParams!['max'] as double;

    return (normalizedValue * (max - min)) + min;
  }

  /// Get minimum months required for prediction
  int get minimumMonthsRequired => MIN_MONTHS_REQUIRED;

  /// Dispose resources
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _normParams = null;
    _isInitialized = false;
    Debug.printLog("🗑️ AI Expense Service disposed");
  }
}