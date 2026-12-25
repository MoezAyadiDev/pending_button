import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pending_button/pending_button.dart';

const _work = Duration(milliseconds: 200);
const _label = 'Save';

/// Lets a test rebuild the parent of the button, or remove the button.
class _Host {
  late StateSetter _setState;
  bool _visible = true;

  Future<void> pump(WidgetTester tester, Widget Function() button) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              _setState = setState;
              return Center(child: _visible ? button() : const SizedBox());
            },
          ),
        ),
      ),
    );
    // The button measures itself on its first frame.
    await tester.pump();
  }

  void rebuild() => _setState(() {});

  void removeButton() => _setState(() => _visible = false);
}

/// Pumps [duration] in small steps, so chained timers and animations all run.
Future<void> _advance(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  for (var time = Duration.zero; time < duration; time += step) {
    await tester.pump(step);
  }
}

/// Long enough for the work, the 1-second display and the animations.
Future<void> _finish(WidgetTester tester) =>
    _advance(tester, const Duration(seconds: 3));

Future<int> _succeed() => Future.delayed(_work, () => 42);

Future<int> _fail() => Future.delayed(_work, () => throw Exception('failed'));

double _loadingOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byType(CircularProgressIndicator),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  group('callbacks run exactly once', () {
    for (final fails in [false, true]) {
      for (final rebuilds in [0, 1, 3]) {
        testWidgets('${fails ? 'error' : 'success'}, $rebuilds rebuild(s)', (
          tester,
        ) async {
          final host = _Host();
          final successes = <Object?>[];
          final errors = <Object?>[];
          await host.pump(
            tester,
            () => PendingButton(
              asynFunction: fails ? _fail : _succeed,
              onSuccess: successes.add,
              onError: errors.add,
              child: const Text(_label),
            ),
          );

          await tester.tap(find.text(_label));
          await _advance(tester, _work + const Duration(milliseconds: 50));
          for (var i = 0; i < rebuilds; i++) {
            host.rebuild();
            await tester.pump(const Duration(milliseconds: 50));
          }
          await _finish(tester);

          expect(successes, fails ? isEmpty : [42]);
          expect(errors, fails ? [isException] : isEmpty);
        });
      }
    }

    testWidgets('when onSuccess rebuilds the parent', (tester) async {
      final host = _Host();
      var successes = 0;
      await host.pump(
        tester,
        () => PendingButton(
          asynFunction: _succeed,
          onSuccess: (_) {
            successes++;
            host.rebuild();
          },
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await _finish(tester);

      expect(successes, 1);
    });

    testWidgets('as soon as the future completes', (tester) async {
      var successes = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          asynFunction: _succeed,
          onSuccess: (_) => successes++,
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await tester.pump(_work - const Duration(milliseconds: 1));
      expect(successes, 0);
      await tester.pump(const Duration(milliseconds: 1));
      expect(successes, 1);

      await _finish(tester);
    });
  });

  group('the action runs once', () {
    testWidgets('on a double tap during an async beforeFunction', (
      tester,
    ) async {
      var runs = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          beforeFunction: () => Future.delayed(_work, () => true),
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text(_label));
      await _finish(tester);

      expect(runs, 1);
    });

    testWidgets('on two taps in the same frame', (tester) async {
      var runs = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await tester.tap(find.text(_label));
      await _finish(tester);

      expect(runs, 1);
    });
  });

  group('beforeFunction', () {
    testWidgets('returning false skips the action, then works again', (
      tester,
    ) async {
      var allowed = false;
      var runs = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          beforeFunction: () => allowed,
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await _finish(tester);
      expect(runs, 0);

      allowed = true;
      await tester.tap(find.text(_label));
      await _finish(tester);
      expect(runs, 1);
    });

    testWidgets('throwing skips the action, then works again', (tester) async {
      final controller = PendingButtonController();
      final uncaught = <Object>[];
      final errors = <Object?>[];
      var broken = true;
      var runs = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          autoRun: controller,
          beforeFunction: () async {
            if (broken) throw StateError('before');
            return true;
          },
          asynFunction: () {
            runs++;
            return _succeed();
          },
          onError: errors.add,
          child: const Text(_label),
        ),
      );

      runZonedGuarded(controller.run, (error, _) => uncaught.add(error));
      await _finish(tester);
      expect(runs, 0);
      expect(uncaught, [isStateError]);
      expect(errors, isEmpty);

      broken = false;
      await tester.tap(find.text(_label));
      await _finish(tester);
      expect(runs, 1);
    });
  });

  group('a function typed dynamic that returns a Future', () {
    for (final fails in [false, true]) {
      testWidgets(fails ? 'calls onError' : 'calls onSuccess with the value', (
        tester,
      ) async {
        final successes = <Object?>[];
        final errors = <Object?>[];
        dynamic action() => fails ? _fail() : _succeed();
        await _Host().pump(
          tester,
          () => PendingButton(
            asynFunction: action,
            onSuccess: successes.add,
            onError: errors.add,
            child: const Text(_label),
          ),
        );

        await tester.tap(find.text(_label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(_loadingOpacity(tester), greaterThan(0));
        expect(successes, isEmpty);

        await _finish(tester);
        expect(successes, fails ? isEmpty : [42]);
        expect(errors, fails ? [isException] : isEmpty);
      });
    }
  });

  group('a synchronous function', () {
    testWidgets('calls onSuccess without a loading state', (tester) async {
      final successes = <Object?>[];
      await _Host().pump(
        tester,
        () => PendingButton(
          asynFunction: () => 7,
          onSuccess: successes.add,
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      expect(successes, [7]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_loadingOpacity(tester), 0);
    });

    testWidgets('that throws calls onError', (tester) async {
      final errors = <Object?>[];
      await _Host().pump(
        tester,
        () => PendingButton(
          asynFunction: () => throw Exception('failed'),
          onError: errors.add,
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await _finish(tester);

      expect(errors, [isException]);
    });
  });

  for (final isAsync in [false, true]) {
    testWidgets('an exception in onSuccess does not call onError '
        '(${isAsync ? 'async' : 'sync'} function)', (tester) async {
      final controller = PendingButtonController();
      final uncaught = <Object>[];
      final errors = <Object?>[];
      var runs = 0;
      await _Host().pump(
        tester,
        () => PendingButton(
          autoRun: controller,
          asynFunction: () {
            runs++;
            return isAsync ? _succeed() : 1;
          },
          onSuccess: (_) => throw StateError('onSuccess'),
          onError: errors.add,
          child: const Text(_label),
        ),
      );

      // The second run checks that the button is still usable.
      for (var i = 1; i <= 2; i++) {
        runZonedGuarded(controller.run, (error, _) => uncaught.add(error));
        await _finish(tester);
        expect(runs, i);
        expect(uncaught, hasLength(i));
      }
      expect(uncaught, everyElement(isStateError));
      expect(errors, isEmpty);
    });
  }

  // The test framework also fails these if a timer is still pending.
  group('button removed', () {
    for (final fails in [false, true]) {
      testWidgets('while loading (${fails ? 'error' : 'success'}): '
          'no callback', (tester) async {
        final host = _Host();
        var callbacks = 0;
        await host.pump(
          tester,
          () => PendingButton(
            asynFunction: fails ? _fail : _succeed,
            onSuccess: (_) => callbacks++,
            onError: (_) => callbacks++,
            child: const Text(_label),
          ),
        );

        await tester.tap(find.text(_label));
        await tester.pump(const Duration(milliseconds: 50));
        host.removeButton();
        await tester.pump();
        await tester.pump(_work);

        expect(callbacks, 0);
      });
    }

    testWidgets('during the result display: the timer is cancelled', (
      tester,
    ) async {
      final host = _Host();
      await host.pump(
        tester,
        () => PendingButton(asynFunction: _succeed, child: const Text(_label)),
      );

      await tester.tap(find.text(_label));
      await _advance(tester, _work + const Duration(milliseconds: 100));
      host.removeButton();
      await tester.pump();
    });

    testWidgets('during beforeFunction: the action does not run', (
      tester,
    ) async {
      final host = _Host();
      var runs = 0;
      await host.pump(
        tester,
        () => PendingButton(
          beforeFunction: () => Future.delayed(_work, () => true),
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      await tester.tap(find.text(_label));
      await tester.pump(const Duration(milliseconds: 50));
      host.removeButton();
      await _finish(tester);

      expect(runs, 0);
    });
  });

  group('PendingButtonController', () {
    for (final hasBefore in [false, true]) {
      testWidgets('run() is ignored while running '
          '(${hasBefore ? 'with' : 'without'} beforeFunction)', (tester) async {
        final controller = PendingButtonController();
        var runs = 0;
        await _Host().pump(
          tester,
          () => PendingButton(
            autoRun: controller,
            beforeFunction: hasBefore
                ? () => Future.delayed(_work, () => true)
                : null,
            asynFunction: () {
              runs++;
              return _succeed();
            },
            child: const Text(_label),
          ),
        );

        controller.run();
        await tester.pump(const Duration(milliseconds: 50));
        controller.run();
        await tester.tap(find.text(_label), warnIfMissed: false);
        await _finish(tester);
        expect(runs, 1);

        controller.run();
        await _finish(tester);
        expect(runs, 2);
      });
    }

    testWidgets('can be replaced when the parent rebuilds', (tester) async {
      final host = _Host();
      final first = PendingButtonController();
      var controller = first;
      var runs = 0;
      await host.pump(
        tester,
        () => PendingButton(
          autoRun: controller,
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      controller = PendingButtonController();
      host.rebuild();
      await tester.pump();

      first.run();
      await _finish(tester);
      expect(runs, 0);

      controller.run();
      await _finish(tester);
      expect(runs, 1);
    });

    testWidgets('keeps working when it moves to a new button', (tester) async {
      final host = _Host();
      final controller = PendingButtonController();
      var key = const ValueKey(1);
      var runs = 0;
      await host.pump(
        tester,
        () => PendingButton(
          key: key,
          autoRun: controller,
          asynFunction: () {
            runs++;
            return _succeed();
          },
          child: const Text(_label),
        ),
      );

      key = const ValueKey(2);
      host.rebuild();
      await tester.pump();
      await tester.pump();
      controller.run();
      await _finish(tester);

      expect(runs, 1);
    });
  });

  testWidgets('can be used again after the 1-second display', (tester) async {
    final successes = <Object?>[];
    await _Host().pump(
      tester,
      () => PendingButton(
        asynFunction: _succeed,
        onSuccess: successes.add,
        child: const Text(_label),
      ),
    );

    await tester.tap(find.text(_label));
    await _advance(tester, const Duration(milliseconds: 700));
    await tester.tap(find.text(_label), warnIfMissed: false);
    await _finish(tester);
    expect(successes, [42]);

    await tester.tap(find.text(_label));
    await _finish(tester);
    expect(successes, [42, 42]);
  });

  testWidgets('a rebuild during the display does not cancel the next run', (
    tester,
  ) async {
    final host = _Host();
    var successes = 0;
    await host.pump(
      tester,
      () => PendingButton(
        asynFunction: () => Future.delayed(const Duration(seconds: 2)),
        onSuccess: (_) => successes++,
        child: const Text(_label),
      ),
    );

    await tester.tap(find.text(_label));
    await _advance(tester, const Duration(milliseconds: 2900));
    host.rebuild();
    await _advance(tester, const Duration(milliseconds: 600));
    successes = 0;
    await tester.tap(find.text(_label));
    await _advance(tester, const Duration(seconds: 5));

    expect(successes, 1);
  });

  testWidgets('uses the material_ui theme of the app', (tester) async {
    const primary = Color(0xFFFF0000);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: const ColorScheme.light(primary: primary),
        ),
        home: Center(
          child: PendingButton(asynFunction: () {}, child: const Text(_label)),
        ),
      ),
    );
    await tester.pump();

    final ink = tester.widget<Ink>(find.byType(Ink));
    expect((ink.decoration as BoxDecoration).color, primary);
  });
}
