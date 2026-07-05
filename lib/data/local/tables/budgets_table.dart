import 'package:drift/drift.dart';

class Budgets extends Table {
  TextColumn get id => text()(); // deterministic: 'budget_{monthlyPeriodId}_{categoryId}'
  TextColumn get monthlyPeriodId => text()();
  TextColumn get categoryId => text()();
  IntColumn get limitAmountMinor => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
