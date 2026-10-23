import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('RoadHazardApp builds with a localized title', (tester) async {
    await tester.pumpWidget(const RoadHazardApp());
    await tester.pump();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final context = tester.element(find.byType(Scaffold).first);
    expect(app.onGenerateTitle!(context), 'NogorSheba');
    expect(AppLocalizations.of(context).appTitle, 'NogorSheba');
  });
}
