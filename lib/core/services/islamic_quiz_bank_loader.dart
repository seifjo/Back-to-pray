import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/islamic_quiz.dart';

/// Loads the educational quiz bank from assets.
class IslamicQuizBankLoader {
  IslamicQuizBankLoader({this.assetPath = 'assets/quiz/questions_bank.json'});

  final String assetPath;

  Future<List<QuizQuestion>> load() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = json.decode(raw);
    if (decoded is! Map) {
      throw StateError('Quiz bank root must be a map');
    }
    final items = decoded['items'];
    if (items is! List) {
      throw StateError('Quiz bank missing items');
    }
    final out = <QuizQuestion>[];
    for (final item in items) {
      if (item is Map) {
        out.add(QuizQuestion.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return out;
  }
}
