import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_calculator/main.dart';
import 'package:smart_calculator/models/calculation.dart';
import 'package:smart_calculator/state/calculator_store.dart';
import 'package:smart_calculator/widgets/calculation_tile.dart';

void main() {
  group('CalculatorEngine unit tests (Section 8)', () {
    test('evaluates core operations: 10+5, 10-5, 10*5, 10/4', () {
      final add = CalculatorEngine.evaluate(
        rawA: '10',
        rawB: '5',
        operation: MathOperation.add,
      );
      expect(add.isSuccess, isTrue);
      expect(add.calculation!.result, 15.0);
      expect(add.calculation!.formattedResult, '15');

      final sub = CalculatorEngine.evaluate(
        rawA: '10',
        rawB: '5',
        operation: MathOperation.subtract,
      );
      expect(sub.isSuccess, isTrue);
      expect(sub.calculation!.result, 5.0);
      expect(sub.calculation!.formattedResult, '5');

      final mul = CalculatorEngine.evaluate(
        rawA: '10',
        rawB: '5',
        operation: MathOperation.multiply,
      );
      expect(mul.isSuccess, isTrue);
      expect(mul.calculation!.result, 50.0);
      expect(mul.calculation!.formattedResult, '50');

      final div = CalculatorEngine.evaluate(
        rawA: '10',
        rawB: '4',
        operation: MathOperation.divide,
      );
      expect(div.isSuccess, isTrue);
      expect(div.calculation!.result, 2.5);
      expect(div.calculation!.formattedResult, '2.5');
    });

    test('supports negative and decimal numbers (-3 + 1.5 = -1.5)', () {
      final res = CalculatorEngine.evaluate(
        rawA: '-3',
        rawB: '1.5',
        operation: MathOperation.add,
      );
      expect(res.isSuccess, isTrue);
      expect(res.calculation!.result, -1.5);
      expect(res.calculation!.formattedResult, '-1.5');
    });

    test('supports extension operations: modulo and power', () {
      final mod = CalculatorEngine.evaluate(
        rawA: '10',
        rawB: '3',
        operation: MathOperation.modulo,
      );
      expect(mod.isSuccess, isTrue);
      expect(mod.calculation!.result, 1.0);
      expect(mod.calculation!.formattedResult, '1');

      final pow = CalculatorEngine.evaluate(
        rawA: '2',
        rawB: '8',
        operation: MathOperation.power,
      );
      expect(pow.isSuccess, isTrue);
      expect(pow.calculation!.result, 256.0);
      expect(pow.calculation!.formattedResult, '256');
    });

    test('rejects empty, invalid, division/modulo by zero, and non-finite results', () {
      expect(
        CalculatorEngine.evaluate(
          rawA: '',
          rawB: '5',
          operation: MathOperation.add,
        ).isSuccess,
        isFalse,
      );
      expect(
        CalculatorEngine.evaluate(
          rawA: 'abc',
          rawB: '5',
          operation: MathOperation.add,
        ).isSuccess,
        isFalse,
      );
      expect(
        CalculatorEngine.evaluate(
          rawA: '10',
          rawB: '0',
          operation: MathOperation.divide,
        ).isSuccess,
        isFalse,
      );
      expect(
        CalculatorEngine.evaluate(
          rawA: '10',
          rawB: '0',
          operation: MathOperation.modulo,
        ).isSuccess,
        isFalse,
      );
      expect(
        CalculatorEngine.evaluate(
          rawA: 'NaN',
          rawB: '2',
          operation: MathOperation.add,
        ).isSuccess,
        isFalse,
      );
      expect(
        CalculatorEngine.evaluate(
          rawA: '1e308',
          rawB: '10',
          operation: MathOperation.multiply,
        ).isSuccess,
        isFalse,
      );
    });
  });

  group('SmartCalculatorApp widget & integration tests', () {
    Future<void> enterAndCalculate(
      WidgetTester tester,
      String a,
      String b,
      MathOperation op,
    ) async {
      await tester.enterText(find.byKey(const Key('input_number_a')), a);
      await tester.enterText(find.byKey(const Key('input_number_b')), b);
      await tester.tap(find.byKey(Key('op_${op.key}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('calculate_button')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'performs valid calculations, rejects invalid input without adding history, and resets inputs while keeping history',
      (tester) async {
        final store = CalculatorStore(enablePersistence: false);
        await tester.pumpWidget(SmartCalculatorApp(store: store));

        // Static operations list is present
        expect(find.byKey(const Key('static_operations_list')), findsOneWidget);

        // 10 + 5 = 15
        await enterAndCalculate(tester, '10', '5', MathOperation.add);
        expect(find.text('10 + 5'), findsWidgets);
        expect(find.text('= 15'), findsWidgets);
        expect(store.history.length, 1);

        // -3 + 1.5 = -1.5
        await enterAndCalculate(tester, '-3', '1.5', MathOperation.add);
        expect(find.text('= -1.5'), findsWidgets);
        expect(store.history.length, 2);

        // 10 / 0 -> error, no new history
        await enterAndCalculate(tester, '10', '0', MathOperation.divide);
        expect(find.byKey(const Key('error_banner')), findsOneWidget);
        expect(find.text('Cannot divide by zero.'), findsOneWidget);
        expect(store.history.length, 2);

        // Reset clears inputs only, keeps history
        await tester.tap(find.byKey(const Key('reset_button')));
        await tester.pumpAndSettle();
        final fieldA = tester.widget<TextField>(
          find.byKey(const Key('input_number_a')),
        );
        final fieldB = tester.widget<TextField>(
          find.byKey(const Key('input_number_b')),
        );
        expect(fieldA.controller?.text, isEmpty);
        expect(fieldB.controller?.text, isEmpty);
        expect(store.history.length, 2);
      },
    );

    testWidgets(
      'supports Calculator -> Detail reuse without adding a record, plus share and reference callbacks',
      (tester) async {
        String? sharedText;
        Uri? launchedUri;
        final store = CalculatorStore(enablePersistence: false);

        await tester.pumpWidget(
          SmartCalculatorApp(
            store: store,
            onShareOverride: (text, subject) async {
              sharedText = text;
            },
            onLaunchUrlOverride: (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        );

        await enterAndCalculate(tester, '10', '4', MathOperation.divide);
        expect(store.history.length, 1);

        // Reset inputs so we can verify Reuse restores them
        await tester.tap(find.byKey(const Key('reset_button')));
        await tester.pumpAndSettle();

        // Tap row directly from CalculatorScreen -> DetailScreen
        await tester.tap(find.byType(CalculationTile).first);
        await tester.pumpAndSettle();

        expect(find.text('Calculation Detail'), findsOneWidget);
        expect(find.text('10 ÷ 4'), findsOneWidget);
        expect(find.text('= 2.5'), findsOneWidget);

        // Share & Reference actions
        await tester.ensureVisible(
          find.byKey(const Key('detail_share_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('detail_share_button')));
        await tester.pumpAndSettle();
        expect(sharedText, contains('10 ÷ 4'));
        expect(sharedText, contains('2.5'));

        await tester.ensureVisible(
          find.byKey(const Key('detail_reference_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('detail_reference_button')));
        await tester.pumpAndSettle();
        expect(launchedUri?.scheme, 'https');

        // Reuse returns to CalculatorScreen and restores inputs & operator WITHOUT adding history
        await tester.ensureVisible(
          find.byKey(const Key('detail_reuse_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('detail_reuse_button')));
        await tester.pumpAndSettle();

        final fieldA = tester.widget<TextField>(
          find.byKey(const Key('input_number_a')),
        );
        final fieldB = tester.widget<TextField>(
          find.byKey(const Key('input_number_b')),
        );
        expect(fieldA.controller?.text, '10');
        expect(fieldB.controller?.text, '4');
        expect(
          tester
              .widget<Text>(find.byKey(const Key('selected_operator_badge')))
              .data,
          '÷',
        );
        expect(store.history.length, 1);
      },
    );

    testWidgets(
      'synchronizes HistoryScreen and CalculatorScreen on delete, clear, search/filter, and dark mode toggle',
      (tester) async {
        final store = CalculatorStore(enablePersistence: false);
        await tester.pumpWidget(SmartCalculatorApp(store: store));

        await enterAndCalculate(tester, '10', '5', MathOperation.multiply);
        await enterAndCalculate(tester, '10', '3', MathOperation.modulo);
        expect(store.history.length, 2);

        // Toggle Dark Mode
        expect(store.isDarkMode, isFalse);
        await tester.tap(find.byKey(const Key('theme_toggle_button')));
        await tester.pumpAndSettle();
        expect(store.isDarkMode, isTrue);

        // Navigate Calculator -> History
        await tester.tap(find.byKey(const Key('open_history_button')));
        await tester.pumpAndSettle();
        expect(find.text('History (2)'), findsOneWidget);

        // Search filter
        await tester.enterText(
          find.byKey(const Key('history_search_field')),
          '50',
        );
        await tester.pumpAndSettle();
        expect(find.byType(CalculationTile), findsOneWidget);

        // Clear search
        await tester.enterText(
          find.byKey(const Key('history_search_field')),
          '',
        );
        await tester.pumpAndSettle();
        expect(find.byType(CalculationTile), findsNWidgets(2));

        // Long press first item -> confirm delete
        await tester.longPress(find.byType(CalculationTile).first);
        await tester.pumpAndSettle();
        expect(find.text('Delete Calculation'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(store.history.length, 1);
        expect(find.text('History (1)'), findsOneWidget);

        // Clear all history with confirmation
        await tester.tap(find.byKey(const Key('history_clear_all_button')));
        await tester.pumpAndSettle();
        expect(find.text('Clear History'), findsOneWidget);
        await tester.tap(find.text('Clear All'));
        await tester.pumpAndSettle();

        expect(store.history, isEmpty);

        // Navigate back to CalculatorScreen -> synchronized empty history
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Recent History (0)'), findsOneWidget);
      },
    );
  });
}
