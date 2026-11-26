import 'package:flutter_test/flutter_test.dart';
import 'package:slay_flutter/features/finance/data/finance_seed_categories.dart';
import 'package:slay_flutter/features/finance/domain/finance_category.dart';

void main() {
  group('financeSeedCategories', () {
    test('los ids no se repiten y son un subconjunto de los rangos originales', () {
      final ids = financeSeedCategories.map((c) => c.id).toList();
      final idSet = ids.toSet();
      expect(idSet.length, equals(ids.length), reason: 'No deben existir ids duplicados');

      final incomeRegex = RegExp(r'^a1000000-0000-4000-8000-0000000000(\d{2})$');
      final expenseRegex = RegExp(r'^b2000000-0000-4000-8000-0000000000(\d{2})$');

      final incomes = financeSeedCategories
          .where((c) => c.type == FinanceCategoryType.income)
          .toList();
      final expenses = financeSeedCategories
          .where((c) => c.type == FinanceCategoryType.expense)
          .toList();

      expect(incomes.length, equals(6));
      expect(expenses.length, equals(12));
      expect(financeSeedCategories.length, equals(18));

      for (final cat in incomes) {
        final match = incomeRegex.firstMatch(cat.id);
        expect(
          match,
          isNotNull,
          reason: 'El id ${cat.id} no cumple el formato esperado para ingresos',
        );
        final numPart = int.parse(match!.group(1)!);
        expect(
          numPart >= 1 && numPart <= 10,
          isTrue,
          reason: 'El id ${cat.id} debe pertenecer al rango original 01..10',
        );
      }

      for (final cat in expenses) {
        final match = expenseRegex.firstMatch(cat.id);
        expect(
          match,
          isNotNull,
          reason: 'El id ${cat.id} no cumple el formato esperado para gastos',
        );
        final numPart = int.parse(match!.group(1)!);
        expect(
          numPart >= 1 && numPart <= 15,
          isTrue,
          reason: 'El id ${cat.id} debe pertenecer al rango original 01..15',
        );
      }
    });

    test('ningún nombre contiene palabras personales del autor o inglés', () {
      const forbiddenWords = [
        'Familia',
        'familia',
        'Familia',
        'Contacto',
        'Beca',
        'Temu',
        'Trabajos extra',
        'Moto',
        'Opl',
        'Other',
      ];

      for (final cat in financeSeedCategories) {
        final lowerName = cat.name.toLowerCase();
        for (final word in forbiddenWords) {
          expect(
            lowerName.contains(word.toLowerCase()),
            isFalse,
            reason: 'La categoría "${cat.name}" contiene la palabra prohibida "$word"',
          );
        }
      }
    });

    test('cada categoría tiene emoji como ícono, color de la paleta y sortOrder ordenado', () {
      final incomes = financeSeedCategories
          .where((c) => c.type == FinanceCategoryType.income)
          .toList();
      final expenses = financeSeedCategories
          .where((c) => c.type == FinanceCategoryType.expense)
          .toList();

      for (var i = 0; i < incomes.length; i++) {
        final cat = incomes[i];
        expect(cat.sortOrder, equals(i));
        expect(cat.icon, isNotNull);
        expect(cat.icon!.isNotEmpty, isTrue);
        expect(cat.name.endsWith(cat.icon!), isTrue);
        expect(financeCategoryPalette.contains(cat.color), isTrue);
      }

      for (var i = 0; i < expenses.length; i++) {
        final cat = expenses[i];
        expect(cat.sortOrder, equals(i));
        expect(cat.icon, isNotNull);
        expect(cat.icon!.isNotEmpty, isTrue);
        expect(cat.name.endsWith(cat.icon!), isTrue);
        expect(financeCategoryPalette.contains(cat.color), isTrue);
      }
    });
  });
}
