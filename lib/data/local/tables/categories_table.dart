import 'package:drift/drift.dart';

enum EntryType { income, expense, transfer }

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => textEnum<EntryType>()();
  TextColumn get icon => text().nullable()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}
