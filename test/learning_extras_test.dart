import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equilearn/learning/assessment_content.dart';
import 'package:equilearn/learning/learning_content.dart';
import 'package:equilearn/learning/video_content.dart';
import 'package:equilearn/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'pretest and posttest each have fifteen distinct four-choice questions',
    () {
      expect(pretestQuestions, hasLength(15));
      expect(posttestQuestions, hasLength(15));
      expect(
        pretestQuestions
            .map((question) => question.prompt)
            .toSet()
            .intersection(
              posttestQuestions.map((question) => question.prompt).toSet(),
            ),
        isEmpty,
      );

      for (final question in [...pretestQuestions, ...posttestQuestions]) {
        expect(question.options, hasLength(4), reason: question.prompt);
        expect(question.options.toSet(), hasLength(4), reason: question.prompt);
        expect(
          question.correctIndex,
          inInclusiveRange(0, question.options.length - 1),
          reason: question.prompt,
        );
        expect(question.explanation, isNotEmpty, reason: question.prompt);
        expect(
          learningModules.any((module) => module.id == question.moduleId),
          isTrue,
          reason: question.prompt,
        );
      }
    },
  );

  test('keempat pilihan setiap soal seimbang panjangnya dan kunci jawaban tersebar', () {
    for (final question in [...pretestQuestions, ...posttestQuestions]) {
      final wordCounts = question.options
          .map((option) => option.trim().split(RegExp(r'\s+')).length)
          .toList();
      final shortest = wordCounts.reduce((a, b) => a < b ? a : b);
      final longest = wordCounts.reduce((a, b) => a > b ? a : b);
      expect(
        longest - shortest,
        lessThanOrEqualTo(2),
        reason: '${question.prompt} → $wordCounts',
      );
      expect(shortest, greaterThanOrEqualTo(2), reason: question.prompt);
    }

    // Posisi jawaban benar disebar supaya siswa tidak bisa menebak selalu
    // opsi yang sama.
    expect(
      {
        ...pretestQuestions.map((question) => question.correctIndex),
        ...posttestQuestions.map((question) => question.correctIndex),
      },
      {0, 1, 2, 3},
    );
    // Tes alur menjawab soal pertama pretest dengan opsi pertama.
    expect(pretestQuestions.first.correctIndex, 0);
  });

  testWidgets('halaman materi tidak lagi menampilkan banner placeholder', (
    WidgetTester tester,
  ) async {
    await _signIn(tester);
    final materialsButton = find.widgetWithText(FilledButton, 'Lihat Materi');
    await _scrollTo(tester, materialsButton);
    await tester.tap(materialsButton);
    await tester.pumpAndSettle();

    final moduleCard = find.byKey(
      ValueKey('module-card-${learningModules.first.id}'),
    );
    await _scrollTo(tester, moduleCard);
    await tester.tap(moduleCard);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('module-detail-title')), findsOneWidget);
    expect(find.text('Tujuan belajar'), findsOneWidget);
    expect(
      find.textContaining('Ilustrasi khusus belum tersedia'),
      findsNothing,
      reason: 'banner ilustrasi placeholder sudah dihapus',
    );
    expect(
      find.textContaining('Video bahasa isyarat khusus belum tersedia'),
      findsNothing,
      reason: 'kotak kuning placeholder sudah dihapus',
    );
  });

  test('katalog menyediakan satu video YouTube dan ringkasan teks untuk setiap modul video', () {
    expect(learningVideos, hasLength(6));
    expect(learningVideos.map((video) => video.moduleId).toSet(), hasLength(6));
    for (final video in learningVideos) {
      expect(video.textAlternative, isNotEmpty, reason: video.title);
      expect(video.hasPlayableVideo, isTrue, reason: video.title);
      expect(video.hasSubtitles, isFalse, reason: video.title);
      expect(video.duration, isNull, reason: video.title);
    }
  });

  testWidgets('tab Belajar hanya menampilkan pilihan pretest dan posttest', (
    WidgetTester tester,
  ) async {
    await _signIn(tester);
    await tester.tap(find.text('Belajar'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih kegiatan belajar'), findsOneWidget);
    expect(find.text('Materi Pembelajaran'), findsNothing);
    expect(find.text('Video Pembelajaran'), findsNothing);
    await _scrollTo(tester, find.text('Pretest'));
    expect(find.text('Pretest'), findsOneWidget);
    await _scrollTo(tester, find.text('Posttest'));
    expect(find.text('Posttest'), findsOneWidget);

    final pretestButton = find.widgetWithText(FilledButton, 'Mulai Pretest');
    await _scrollTo(tester, pretestButton);
    await tester.tap(pretestButton);
    await tester.pumpAndSettle();
    expect(find.text('Soal 1 dari 15'), findsOneWidget);
  });

  testWidgets('dashboard membuka katalog video dan halaman ringkasan teks', (
    WidgetTester tester,
  ) async {
    await _openVideoCatalogue(tester);
    expect(find.text('Video Pembelajaran'), findsOneWidget);
    expect(find.text('Pilih video belajar'), findsOneWidget);

    final playButton = find.widgetWithText(OutlinedButton, 'Putar video').first;
    await _scrollTo(tester, playButton);
    await tester.tap(playButton);
    await tester.pumpAndSettle();

    expect(find.text('Perangkat di Sekitarku'), findsOneWidget);
    final notice = find.textContaining(
      'Tonton video atau dengarkan ringkasan.',
    );
    await _scrollTo(tester, notice);
    expect(notice, findsOneWidget);
    final summaryHeading = find.text('Ringkasan teks');
    await _scrollTo(tester, summaryHeading);
    expect(summaryHeading, findsOneWidget);

    final markSummary = find.byKey(const ValueKey('mark-demo-summary-read'));
    await _scrollTo(tester, markSummary);
    await tester.tap(markSummary);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ringkasan selesai dipelajari.'), findsWidgets);

    await tester.tap(find.byTooltip('Kembali ke daftar video'));
    await tester.pumpAndSettle();
    expect(find.text('Video Pembelajaran'), findsOneWidget);
  });

  testWidgets('pencarian video menyaring demo berdasarkan ringkasan', (
    WidgetTester tester,
  ) async {
    await _openVideoCatalogue(tester);
    final searchField = find.byKey(const ValueKey('video-search'));
    await tester.enterText(searchField, 'tanaman');
    await tester.pumpAndSettle();
    expect(find.text('Merawat Tanaman Bersama'), findsOneWidget);
    expect(find.text('Perangkat di Sekitarku'), findsNothing);
  });

  testWidgets(
    'pretest menyimpan pilihan saat berpindah, review sebelum submit, lalu posttest membandingkan skor',
    (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      await _signIn(tester);
      await tester.tap(find.text('Belajar'));
      await tester.pumpAndSettle();
      final pretestButton = find.widgetWithText(FilledButton, 'Mulai Pretest');
      await _scrollTo(tester, pretestButton);
      await tester.ensureVisible(pretestButton);
      await tester.pumpAndSettle();
      await tester.tap(pretestButton);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('assessment-option-0')));
      await tester.pumpAndSettle();
      final nextButton = find.byKey(const ValueKey('assessment-next'));
      await _scrollTo(tester, nextButton);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      final previousButton = find.byKey(const ValueKey('assessment-previous'));
      await _scrollTo(tester, previousButton);
      await tester.tap(previousButton);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('assessment-option-0')),
          matching: find.byIcon(Icons.radio_button_checked_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('assessment-option-0')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsNothing,
      );
      await _scrollTo(tester, nextButton);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();

      await _answerRemainingQuestions(tester, pretestQuestions, startAt: 1);
      expect(find.text('Periksa jawaban'), findsOneWidget);
      expect(find.textContaining('Masih ada'), findsNothing);
      final submitAssessment = find.byKey(const ValueKey('assessment-submit'));
      await _scrollTo(tester, submitAssessment);
      await tester.pumpAndSettle();
      await tester.tap(submitAssessment);
      await tester.pumpAndSettle();

      expect(find.text('Pretest selesai'), findsOneWidget);
      expect(find.text('Nilai: 15 dari 15'), findsOneWidget);
      expect(find.textContaining('bukan diagnosis'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali ke Menu Belajar'));
      await tester.pumpAndSettle();
      final posttestButton = find.widgetWithText(
        FilledButton,
        'Mulai Posttest',
      );
      await _scrollTo(tester, posttestButton);
      await tester.tap(posttestButton);
      await tester.pumpAndSettle();
      await _answerRemainingQuestions(tester, posttestQuestions);
      await _scrollTo(tester, find.byKey(const ValueKey('assessment-submit')));
      await tester.tap(find.byKey(const ValueKey('assessment-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Posttest selesai'), findsOneWidget);
      expect(find.text('Nilai: 15 dari 15'), findsOneWidget);
      expect(
        find.text(
          'Perbandingan sesi: pretest 15 dari 15; posttest 15 dari 15.',
        ),
        findsOneWidget,
      );
      await _scrollTo(tester, find.text('Kembali Belajar'));
      expect(find.text('Kembali Belajar'), findsOneWidget);
      expect(find.text('Ulangi Posttest'), findsOneWidget);
    },
  );
}

Future<void> _signIn(WidgetTester tester) async {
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
  final login = find.byKey(const ValueKey('login-submit'));
  await tester.ensureVisible(login);
  await tester.tap(login);
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}

Future<void> _openVideoCatalogue(WidgetTester tester) async {
  await _signIn(tester);
  final videoButton = find.widgetWithText(FilledButton, 'Lihat Video');
  await _scrollTo(tester, videoButton);
  await tester.tap(videoButton);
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

Future<void> _answerRemainingQuestions(
  WidgetTester tester,
  List<AssessmentQuestion> questions, {
  int startAt = 0,
}) async {
  for (var index = startAt; index < questions.length; index++) {
    final answer = find.byKey(
      ValueKey('assessment-option-${questions[index].correctIndex}'),
    );
    await tester.ensureVisible(answer);
    await tester.tap(answer);
    await tester.pumpAndSettle();
    final nextButton = find.byKey(const ValueKey('assessment-next'));
    await tester.ensureVisible(nextButton);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
  }
}
