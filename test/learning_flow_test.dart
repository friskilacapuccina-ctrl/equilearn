import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equilearn/learning/learning_content.dart';
import 'package:equilearn/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'terdapat tujuh modul dengan total tiga puluh lima soal berkunci valid',
    () {
      expect(learningModules, hasLength(7));
      expect(
        learningModules.fold<int>(
          0,
          (count, module) => count + module.questions.length,
        ),
        35,
      );

      for (final module in learningModules) {
        expect(module.questions, hasLength(5), reason: module.title);
        for (final question in module.questions) {
          expect(question.options, isNotEmpty, reason: question.prompt);
          expect(
            question.correctIndex,
            inInclusiveRange(0, question.options.length - 1),
            reason: question.prompt,
          );
          expect(question.explanation, isNotEmpty, reason: question.prompt);
        }
      }
    },
  );

  testWidgets(
    'daftar menampilkan tujuh modul dan setiap kartu membuka detailnya',
    (WidgetTester tester) async {
      await _openModules(tester);

      for (final module in learningModules) {
        final moduleCard = find.byKey(ValueKey('module-card-${module.id}'));
        await _scrollTo(tester, moduleCard);
        expect(find.text(module.title), findsOneWidget);
        await tester.tap(moduleCard);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('module-detail-title')))
              .data,
          module.title,
        );
        expect(find.text('Tujuan belajar'), findsOneWidget);

        await tester.tap(find.byTooltip('Kembali ke Daftar Modul'));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'aktivitas modul dapat dijawab dengan tap dan memberi umpan balik',
    (WidgetTester tester) async {
      await _openModules(tester);
      await tester.tap(
        find.byKey(ValueKey('module-card-${learningModules.first.id}')),
      );
      await tester.pumpAndSettle();

      final activityOption = find.byKey(const ValueKey('activity-option-0'));
      await _scrollTo(tester, activityOption);
      await tester.tap(activityOption);
      await tester.pumpAndSettle();

      expect(
        find.textContaining(learningModules.first.activity.feedback),
        findsOneWidget,
      );
      expect(find.text('Lanjut ke Evaluasi · 5 soal'), findsOneWidget);
    },
  );

  testWidgets('evaluasi memberi skor, progres sesi, dan kesempatan mengulang', (
    WidgetTester tester,
  ) async {
    await _openModules(tester);
    final module = learningModules.first;
    await tester.tap(find.byKey(ValueKey('module-card-${module.id}')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('module-detail-title')))
          .data,
      module.title,
    );
    final startQuiz = find.byKey(const ValueKey('module-quiz-start'));
    await _scrollTo(tester, startQuiz);
    await tester.tap(startQuiz);
    await tester.pumpAndSettle();

    for (
      var questionIndex = 0;
      questionIndex < module.questions.length;
      questionIndex++
    ) {
      final question = module.questions[questionIndex];
      await tester.tap(
        find.byKey(ValueKey('quiz-answer-${question.correctIndex}')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Jawabanmu benar'), findsOneWidget);

      final next = find.text(
        questionIndex == module.questions.length - 1
            ? 'Lihat Hasil'
            : 'Soal Berikutnya',
      );
      await _scrollTo(tester, next);
      await tester.tap(next);
      await tester.pumpAndSettle();
    }

    expect(find.text('Skor kamu: 5 dari 5'), findsOneWidget);
    expect(find.text('Ulangi Latihan'), findsOneWidget);
    expect(find.textContaining('Skor terbaik: 5 dari 5'), findsOneWidget);

    await tester.tap(find.text('Ulangi Latihan'));
    await tester.pumpAndSettle();
    expect(find.text('Soal 1 dari 5'), findsOneWidget);
  });

  testWidgets('jawaban salah mendapat umpan balik merah dan alasan', (
    WidgetTester tester,
  ) async {
    await _openModules(tester);
    final module = learningModules.first;
    await tester.tap(find.byKey(ValueKey('module-card-${module.id}')));
    await tester.pumpAndSettle();
    final startQuiz = find.byKey(const ValueKey('module-quiz-start'));
    await _scrollTo(tester, startQuiz);
    await tester.tap(startQuiz);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('quiz-answer-1')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Jawabanmu salah.'), findsOneWidget);
    expect(
      find.textContaining(module.questions.first.explanation),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('quiz-answer-1')),
        matching: find.byIcon(Icons.cancel_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(
          ValueKey('quiz-answer-${module.questions.first.correctIndex}'),
        ),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('halaman modul dan evaluasi dapat digulir di ponsel kecil', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;

    await _openModules(tester);
    final finalModuleCard = find.byKey(
      ValueKey('module-card-${learningModules.last.id}'),
    );
    await _scrollTo(tester, finalModuleCard);
    await tester.tap(finalModuleCard);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('module-detail-title')))
          .data,
      learningModules.last.title,
    );

    final startQuiz = find.byKey(const ValueKey('module-quiz-start'));
    await _scrollTo(tester, startQuiz);
    await tester.tap(startQuiz);
    await tester.pumpAndSettle();
    expect(find.text('Soal 1 dari 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _openModules(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    'equilearn.support.v2.readAloud': false,
    'equilearn.support.v2.stepByStep': false,
  });
  await tester.pumpWidget(const EquiLearnApp());
  await tester.pumpAndSettle();
  final welcomeButton = find.text('Ayo mulai belajar');
  if (welcomeButton.evaluate().isNotEmpty) {
    await tester.ensureVisible(welcomeButton);
    await tester.tap(welcomeButton);
    await tester.pumpAndSettle();
  }
  final email = find.byKey(const ValueKey('login-email'));
  await tester.ensureVisible(email);
  await tester.enterText(email, 'siswa@example.com');
  final password = find.byKey(const ValueKey('login-password'));
  await tester.ensureVisible(password);
  await tester.enterText(password, 'belajar123');
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  final loginButton = find.byKey(const ValueKey('login-submit'));
  await tester.ensureVisible(loginButton);
  await tester.tap(loginButton);
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();

  final materialsButton = find.widgetWithText(FilledButton, 'Lihat Materi');
  await _scrollTo(tester, materialsButton);
  await tester.tap(materialsButton);
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  final scrollable = find.byType(Scrollable).last;
  for (var attempt = 0; target.evaluate().isEmpty && attempt < 20; attempt++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
