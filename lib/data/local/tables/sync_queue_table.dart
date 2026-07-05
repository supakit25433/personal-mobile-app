import 'package:drift/drift.dart';

class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()(); // 'transaction' | 'category' | 'account' | 'budget' | 'fixed_cost' | 'monthly_period' | 'investment_asset' | 'investment_transaction'
  TextColumn get entityId => text()();
  TextColumn get payload => text()(); // JSON snapshot
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  @override
  Set<Column> get primaryKey => {id};
}
