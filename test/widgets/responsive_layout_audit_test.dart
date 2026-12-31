import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakshi_vani/core/theme/app_theme.dart';
import 'package:sakshi_vani/data/models/favorite_item.dart';
import 'package:sakshi_vani/features/favorites/presentation/favorites_screen.dart';
import 'package:sakshi_vani/shared/widgets/tactile_button.dart';

void main() {
  for (final Size viewport in const <Size>[
    Size(360, 800),
    Size(768, 1024),
    Size(1280, 720),
  ]) {
    testWidgets(
      'FavoritesScreen empty state & tactile controls have no overflow at ${viewport.width.toInt()}px',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(viewport);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              favoriteItemsProvider('song').overrideWith(
                (Ref ref) async => const <FavoriteItem>[],
              ),
              favoriteItemsProvider('verse').overrideWith(
                (Ref ref) async => const <FavoriteItem>[],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const FavoritesScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.byType(FilledButton), findsOneWidget);
        final Size btnSize = tester.getSize(find.byType(FilledButton));
        expect(btnSize.height, greaterThanOrEqualTo(44));
      },
    );
  }

  testWidgets('TactileButton and TactileSegmentBar meet 44px minimum tap height',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TactileButton(
                onPressed: () {},
                child: const Text('Tap'),
              ),
              SizedBox(
                width: 320,
                child: TactileSegmentBar(
                  labels: const <String>['One', 'Two'],
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(TactileButton)).height, greaterThanOrEqualTo(44));
    expect(tester.getSize(find.byType(TactileSegmentBar)).height, greaterThanOrEqualTo(44));
  });
}
