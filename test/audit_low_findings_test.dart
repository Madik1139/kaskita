import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/errors/error_diagnostic_log.dart';
import 'package:kaskita/core/utils/calculator_engine.dart';
import 'package:kaskita/core/widgets/tactile_card.dart';
import 'package:kaskita/features/transactions/models/transaction_model.dart';

void main() {
  group('Audit Low Findings (L-01 & L-03)', () {
    testWidgets('L-01: TactileCard only mounts InkWell when onTap is provided',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TactileCard(
              child: Text('Static Card'),
            ),
          ),
        ),
      );
      expect(find.byType(InkWell), findsNothing);

      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TactileCard(
              onTap: () => tapped = true,
              child: const Text('Interactive Card'),
            ),
          ),
        ),
      );
      expect(find.byType(InkWell), findsOneWidget);
      await tester.tap(find.text('Interactive Card'));
      expect(tapped, isTrue);
    });

    test('L-03: CalculatorEngine rejects small negative results like 0.1 - 0.5',
        () {
      CalculatorState state = CalculatorState.initial();
      state = CalculatorEngine.inputDigits(state, '0');
      state = CalculatorEngine.inputDecimal(state);
      state = CalculatorEngine.inputDigits(state, '1');
      state = CalculatorEngine.inputOperator(state, CalculatorOperator.subtract);
      state = CalculatorEngine.inputDigits(state, '0');
      state = CalculatorEngine.inputDecimal(state);
      state = CalculatorEngine.inputDigits(state, '5');

      expect(state.error, CalculatorError.negativeResult);
      expect(state.previewAmount, isNull);
    });

    test('L-03: ErrorDiagnosticLog enforces bounded ring-buffer without PII',
        () {
      final ErrorDiagnosticLog log = ErrorDiagnosticLog(maxEntries: 3);
      for (int i = 0; i < 5; i++) {
        log.record(
          source: 'TestSource',
          error: StateError('Secret contact Budi Rp500.000 #$i'),
          stackTrace: StackTrace.current,
        );
      }

      expect(log.entries.length, 3);
      expect(log.entries.first.errorType, 'StateError');
      expect(log.entries.first.source, 'TestSource');
      expect(log.entries.first.topStackFrame, isNotNull);
      // Ensure raw error message (potential PII) is not stored in errorType
      expect(log.entries.first.errorType.contains('Budi'), isFalse);
    });

    test('L-03: ContactOptionModel.fromMap recalculates overdue trustBadge',
        () {
      final DateTime refDate = DateTime(2026, 12, 10);

      final ContactOptionModel lateContact = ContactOptionModel.fromMap(
        <String, Object?>{
          'id': 1,
          'name': 'Budi',
          'net_balance': 50000,
          'trust_badge': 'GOOD',
          'late_count': 0,
          'earliest_due_date': '2026-12-07',
        },
        referenceDate: refDate,
      );
      expect(lateContact.trustBadge, 'LATE');

      final ContactOptionModel warningContact = ContactOptionModel.fromMap(
        <String, Object?>{
          'id': 2,
          'name': 'Riko',
          'net_balance': 100000,
          'trust_badge': 'GOOD',
          'late_count': 0,
          'earliest_due_date': '2026-12-01',
        },
        referenceDate: refDate,
      );
      expect(warningContact.trustBadge, 'WARNING');

      final ContactOptionModel goodContact = ContactOptionModel.fromMap(
        <String, Object?>{
          'id': 3,
          'name': 'Siti',
          'net_balance': 25000,
          'trust_badge': 'LATE',
          'late_count': 0,
          'earliest_due_date': '2026-12-20',
        },
        referenceDate: refDate,
      );
      expect(goodContact.trustBadge, 'GOOD');
    });
  });
}
