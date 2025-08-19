import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class Question {
  final String text;
  final List<String> options;
  final int correctIndex;

  const Question({
    required this.text,
    required this.options,
    required this.correctIndex,
  });

  factory Question.fromJson(Map<String, dynamic> map) {
    final List<dynamic> rawOptions = map['options'] as List<dynamic>;
    return Question(
      text: map['question'] as String,
      options: rawOptions.map((e) => e.toString()).toList(),
      correctIndex: map['correctIndex'] as int,
    );
  }
}

Future<List<Question>> loadQuestionsFromAssets({int limit = 5}) async {
  final String raw = await rootBundle.loadString('assets/questions.json');
  final List<dynamic> data = json.decode(raw) as List<dynamic>;
  final List<Question> questions = data
      .map((e) => Question.fromJson(e as Map<String, dynamic>))
      .toList();
  if (questions.length <= limit) {
    return questions;
  }
  return questions.sublist(0, limit);
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late Future<List<Question>> _futureQuestions;
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  int _score = 0;
  bool _hasStarted = false;
  Timer? _timer;
  int _secondsLeft = 60;

  @override
  void initState() {
    super.initState();
    _futureQuestions = loadQuestionsFromAssets(limit: 5);
  }

  void _goToNext(List<Question> questions) {
    final int? selected = _selectedOptionIndex;
    if (selected == null) return;

    if (selected == questions[_currentIndex].correctIndex) {
      _score += 1;
    }

    if (_currentIndex < questions.length - 1) {
      setState(() {
        _currentIndex += 1;
        _selectedOptionIndex = null;
      });
    } else {
      _showResultDialog(questions.length);
    }
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _score = 0;
      _hasStarted = false;
      _timer?.cancel();
      _secondsLeft = 60;
      _futureQuestions = loadQuestionsFromAssets(limit: 5);
    });
  }

  void _showResultDialog(int total) {
    _timer?.cancel();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Результат'),
          content: Text('Вы набрали $_score из $total'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _restartQuiz();
              },
              child: const Text('Сыграть снова'),
            ),
          ],
        );
      },
    );
  }

  void _startQuiz() {
    setState(() {
      _hasStarted = true;
      _secondsLeft = 60;
      _score = 0;
      _currentIndex = 0;
      _selectedOptionIndex = null;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft -= 1;
        if (_secondsLeft <= 0) {
          timer.cancel();
        }
      });
      if (_secondsLeft <= 0) {
        // Auto-finish when time is up
        _futureQuestions.then((questions) {
          if (!mounted) return;
          _showResultDialog(questions.length);
        });
      }
    });
  }

  String _formatTime(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final String mm = minutes.toString().padLeft(2, '0');
    final String ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Квиз'),
      ),
      body: FutureBuilder<List<Question>>(
        future: _futureQuestions,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Ошибка загрузки вопросов: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final List<Question> questions = snapshot.data ?? <Question>[];
          if (questions.isEmpty) {
            return const Center(child: Text('Нет доступных вопросов'));
          }
          if (!_hasStarted) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Готовы пройти квиз из ${questions.length} вопросов?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 200,
                      child: FilledButton(
                        onPressed: _startQuiz,
                        child: const Text('Старт'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final Question current = questions[_currentIndex];

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Вопрос ${_currentIndex + 1} из ${questions.length}',
                        style: Theme.of(context).textTheme.titleMedium),
                    Row(
                      children: [
                        Text('Счёт: $_score',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(width: 16),
                        Text(
                          'Таймер: ${_formatTime(_secondsLeft)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  current.text,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ...List.generate(current.options.length, (index) {
                  final String option = current.options[index];
                  return Card(
                    child: RadioListTile<int>(
                      value: index,
                      groupValue: _selectedOptionIndex,
                      onChanged: (value) {
                        setState(() {
                          _selectedOptionIndex = value;
                        });
                      },
                      title: Text(option),
                    ),
                  );
                }),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _selectedOptionIndex == null
                        ? null
                        : () => _goToNext(questions),
                    child: Text(
                      _currentIndex == questions.length - 1
                          ? 'Завершить'
                          : 'Далее',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}


