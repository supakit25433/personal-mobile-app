import 'package:drift/drift.dart';

class MonthlyPeriods extends Table {
  TextColumn get id => text()(); // deterministic: 'period_{year}_{month:02d}'
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  DateTimeColumn get generatedAt => dateTime()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
