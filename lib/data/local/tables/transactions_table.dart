import 'package:drift/drift.dart';

import 'categories_table.dart';

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get monthlyPeriodId => text()();
  TextColumn get type => textEnum<EntryType>()();

  TextColumn get categoryId => text().nullable()();
  TextColumn get accountId => text().nullable()();
  TextColumn get fromAccountId => text().nullable()(); // ใช้กับ transfer
  TextColumn get toAccountId => text().nullable()();   // ใช้กับ transfer

  TextColumn get currency => text().withDefault(const Constant('THB'))();
  IntColumn get amountMinor => integer()();
  IntColumn get amountBaseMinor => integer()(); // แปลงเป็นสตางค์ THB แล้ว ใช้ summary เสมอ
  RealColumn get exchangeRate => real().nullable()();

  TextColumn get description => text().nullable()();
  DateTimeColumn get transactionDate => dateTime()();
  TextColumn get sourceFixedCostId => text().nullable()();

  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
