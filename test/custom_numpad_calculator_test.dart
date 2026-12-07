import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaskita/core/widgets/custom_numpad.dart';
import 'package:kaskita/core/widgets/tabular_currency_text.dart';

void main() {
  group('CustomNumpad - Calculator Mode Integration Tests', () {
    testWidgets(
      'toggle ke mode kalkulator, hitung 25.000 + 15.000, tekan = lalu Pakai',
      (WidgetTester tester) async {
        int currentAmount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return Column(
                    children: <Widget>[
                      TabularCurrencyText(amount: currentAmount),
                      CustomNumpad(
                        amount: currentAmount,
                        onAmountChanged: (int val) {
                          setState(() => currentAmount = val);
                        },
                        onSubmit: () {},
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );

        // Buka mode kalkulator
        await tester.tap(
          find.byKey(const ValueKey<String>('numpad_open_calculator_btn')),
        );
        await tester.pump();

        expect(find.text('Numpad'), findsOneWidget);
        expect(find.text('Pakai'), findsOneWidget);

        // Ketik 25.000 + 15.000
        await tester.tap(find.text('2'));
        await tester.pump();
        await tester.tap(find.text('5'));
        await tester.pump();
        await tester.tap(find.text('000'));
        await tester.pump();
        await tester.tap(find.text('+'));
        await tester.pump();
        await tester.tap(find.text('1'));
        await tester.pump();
        await tester.tap(find.text('5'));
        await tester.pump();
        await tester.tap(find.text('000'));
        await tester.pump();

        expect(find.text('25.000 + 15.000'), findsOneWidget);
        expect(find.text('= Rp 40.000'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('calc_equals_btn')),
          findsOneWidget,
        );

        // Tekan '=' -> memperbarui nominal dan tombol berubah ke Pakai
        await tester.tap(find.byKey(const ValueKey<String>('calc_equals_btn')));
        await tester.pump();

        expect(currentAmount, 40000);
        expect(find.text('Rp 40.000'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('calc_apply_btn')),
          findsOneWidget,
        );

        // Tekan 'Pakai' -> kembali ke mode Numpad dengan nominal 40.000
        await tester.tap(find.byKey(const ValueKey<String>('calc_apply_btn')));
        await tester.pump();

        expect(currentAmount, 40000);
        expect(find.text('+50rb'), findsOneWidget);
        expect(find.text('Reset'), findsOneWidget);
      },
    );

    testWidgets(
      'mengisi otomatis nominal awal (50.000) saat membuka kalkulator lalu × 2',
      (WidgetTester tester) async {
        int currentAmount = 50000;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return CustomNumpad(
                    amount: currentAmount,
                    onAmountChanged: (int val) {
                      setState(() => currentAmount = val);
                    },
                    onSubmit: () {},
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('numpad_open_calculator_btn')),
        );
        await tester.pump();

        expect(find.text('50.000'), findsOneWidget);

        await tester.tap(find.text('×'));
        await tester.pump();
        await tester.tap(find.text('2'));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('calc_equals_btn')));
        await tester.pump();

        expect(currentAmount, 100000);
      },
    );

    testWidgets(
      'error pembagian 0 dan hasil minus tidak merusak nominal sebelumnya',
      (WidgetTester tester) async {
        int currentAmount = 30000;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return CustomNumpad(
                    amount: currentAmount,
                    onAmountChanged: (int val) {
                      setState(() => currentAmount = val);
                    },
                    onSubmit: () {},
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('numpad_open_calculator_btn')),
        );
        await tester.pump();

        // Uji bagi 0
        await tester.tap(find.text('÷'));
        await tester.pump();
        await tester.tap(find.text('0'));
        await tester.pump();

        expect(find.text('Tidak bisa dibagi 0'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('calc_equals_btn')));
        await tester.pump();
        expect(currentAmount, 30000);

        // Uji hasil minus (C -> 10 − 25)
        await tester.tap(find.text('C'));
        await tester.pump();
        await tester.tap(find.text('1'));
        await tester.pump();
        await tester.tap(find.text('0'));
        await tester.pump();
        await tester.tap(find.text('−'));
        await tester.pump();
        await tester.tap(find.text('2'));
        await tester.pump();
        await tester.tap(find.text('5'));
        await tester.pump();

        expect(find.text('Hasil tidak boleh minus'), findsOneWidget);
        expect(currentAmount, 30000);
      },
    );

    testWidgets(
      'perubahan nominal eksternal dari parent menyinkronkan kalkulator dan bebas overflow di layar sempit 320px',
      (WidgetTester tester) async {
        int currentAmount = 10000;
        late StateSetter outerSetState;

        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                    outerSetState = setState;
                    return CustomNumpad(
                      amount: currentAmount,
                      onAmountChanged: (int val) {
                        setState(() => currentAmount = val);
                      },
                      onSubmit: () {},
                    );
                  },
                ),
              ),
            ),
          ),
        );

        // Pastikan tidak ada overflow di mode Numpad 320px
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const ValueKey<String>('numpad_open_calculator_btn')),
        );
        await tester.pump();

        // Pastikan tidak ada overflow di mode Kalkulator 320px
        expect(tester.takeException(), isNull);
        expect(find.text('10.000'), findsOneWidget);

        // Simulasikan tombol eksternal seperti "Bayar Penuh" mengubah amount
        outerSetState(() => currentAmount = 75000);
        await tester.pump();

        expect(find.text('75.000'), findsOneWidget);
      },
    );
  });
}
