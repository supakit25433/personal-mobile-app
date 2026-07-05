import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'db_encryption.dart';
import 'tables/accounts_table.dart';
import 'tables/categories_table.dart';
import 'tables/fixed_costs_table.dart';
import 'tables/monthly_periods_table.dart';
import 'tables/transactions_table.dart';
import 'tables/budgets_table.dart';
import 'tables/investment_assets_table.dart';
import 'tables/investment_transactions_table.dart';
import 'tables/sync_queue_table.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  Accounts,
  Categories,
  FixedCosts,
  MonthlyPeriods,
  Transactions,
  Budgets,
  InvestmentAssets,
  InvestmentTransactions,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'expense_tracker.sqlite'));
    final key = await getOrCreateDbEncryptionKey();

    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute("PRAGMA key = '$key';");
        assert(_debugCheckHasCipher(rawDb));
      },
    );
  });
}

// PRAGMA cipher; returns a non-empty result only when the sqlite3mc build is
// actually active. Without this check, a plain (non-encrypted) sqlite3
// silently ignores "PRAGMA key" and the DB would end up unencrypted.
bool _debugCheckHasCipher(Database database) {
  return database.select('PRAGMA cipher;').isNotEmpty;
}
