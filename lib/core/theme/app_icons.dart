import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

/// Centralized, uniform-stroke Lucide icon registry for Smart Khata.
///
/// Using one registry guarantees consistent directional semantics across Home,
/// Parties, Ledger, Cash Book, Daily Closing, Expenses, and Reports.
abstract final class AppIcons {
  // Navigation
  static const IconData home = LucideIcons.house;
  static const IconData parties = LucideIcons.users;
  static const IconData add = LucideIcons.plus;
  static const IconData reports = LucideIcons.chartColumn;
  static const IconData more = LucideIcons.layoutGrid;

  // Entities & Roles
  static const IconData shop = LucideIcons.store;
  static const IconData user = LucideIcons.user;
  static const IconData customer = LucideIcons.users;
  static const IconData addCustomer = LucideIcons.userPlus;
  static const IconData supplier = LucideIcons.truck;
  static const IconData addSupplier = LucideIcons.packagePlus;

  // Financial Operations (consistent directional grammar everywhere)
  /// Customer takes goods on credit (non-cash charge on customer book).
  static const IconData creditGiven = LucideIcons.bookOpenText;

  /// Money received into the shop (customer payment / supplier refund).
  static const IconData moneyIn = LucideIcons.banknoteArrowDown;

  /// Goods bought from a supplier on credit.
  static const IconData supplierPurchase = LucideIcons.package;

  /// Money paid out from the shop (supplier payment / customer refund).
  static const IconData moneyOut = LucideIcons.banknoteArrowUp;

  /// Shop expense outflow.
  static const IconData expense = LucideIcons.receiptIndianRupee;

  /// Cash book / drawer.
  static const IconData cashBook = LucideIcons.wallet;

  /// Daily denomination count & close.
  static const IconData dailyClose = LucideIcons.calculator;

  /// Opening balance entry.
  static const IconData openingBalance = LucideIcons.listPlus;

  /// Reversal / undo posted entry.
  static const IconData reversal = LucideIcons.rotateCcw;

  /// Balance direction arrows (consistent everywhere).
  static const IconData receivable = LucideIcons.arrowDownLeft;
  static const IconData payable = LucideIcons.arrowUpRight;
  static const IconData advance = LucideIcons.piggyBank;
  static const IconData settled = LucideIcons.circleCheck;

  // Payment methods
  static const IconData cash = LucideIcons.banknote;
  static const IconData upi = LucideIcons.qrCode;
  static const IconData bank = LucideIcons.landmark;
  static const IconData rupee = LucideIcons.indianRupee;

  // Form field & category icons
  static const IconData mapPin = LucideIcons.mapPin;
  static const IconData building = LucideIcons.building2;
  static const IconData stickyNote = LucideIcons.stickyNote;
  static const IconData creditLimit = LucideIcons.gauge;
  static const IconData calendarClock = LucideIcons.calendarClock;
  static const IconData electricity = LucideIcons.zap;
  static const IconData maintenance = LucideIcons.wrench;
  static const IconData coffee = LucideIcons.coffee;
  static const IconData box = LucideIcons.box;

  // Controls & Chrome
  static const IconData search = LucideIcons.search;
  static const IconData sort = LucideIcons.arrowUpDown;
  static const IconData filter = LucideIcons.slidersHorizontal;
  static const IconData calendar = LucideIcons.calendar;
  static const IconData clock = LucideIcons.clock;
  static const IconData history = LucideIcons.history;
  static const IconData edit = LucideIcons.pencil;
  static const IconData archive = LucideIcons.archive;
  static const IconData reactivate = LucideIcons.archiveRestore;
  static const IconData delete = LucideIcons.trash2;
  static const IconData phone = LucideIcons.phone;
  static const IconData copy = LucideIcons.copy;
  static const IconData chevronRight = LucideIcons.chevronRight;
  static const IconData chevronLeft = LucideIcons.chevronLeft;
  static const IconData close = LucideIcons.x;
  static const IconData minus = LucideIcons.minus;
  static const IconData check = LucideIcons.check;
  static const IconData checkCircle = LucideIcons.circleCheck;
  static const IconData moreVertical = LucideIcons.ellipsisVertical;
  static const IconData tag = LucideIcons.tag;
  static const IconData layers = LucideIcons.layers;

  // Settings, Liquid Glass & Demo
  static const IconData language = LucideIcons.languages;
  static const IconData themeSystem = LucideIcons.monitor;
  static const IconData themeLight = LucideIcons.sun;
  static const IconData themeDark = LucideIcons.moon;
  static const IconData liquidGlass = LucideIcons.droplets;
  static const IconData normalStyle = LucideIcons.square;
  static const IconData sampleData = LucideIcons.wandSparkles;
  static const IconData offline = LucideIcons.wifiOff;
  static const IconData shieldOk = LucideIcons.shieldCheck;
  static const IconData shieldWarn = LucideIcons.shieldAlert;
  static const IconData info = LucideIcons.info;
  static const IconData alert = LucideIcons.circleAlert;
  static const IconData warning = LucideIcons.triangleAlert;
  static const IconData gallery = LucideIcons.sparkles;
  static const IconData eye = LucideIcons.eye;
  static const IconData eyeOff = LucideIcons.eyeOff;
  static const IconData receipt = LucideIcons.receiptText;
  static const IconData remind = LucideIcons.messageSquareShare;
  static const IconData backspace = LucideIcons.delete;
  static const IconData download = LucideIcons.download;
  static const IconData upload = LucideIcons.upload;
  static const IconData spreadsheet = LucideIcons.fileSpreadsheet;

  /// Canonical icon for a [BalanceKind].
  static IconData forBalance(BalanceKind kind) => switch (kind) {
    BalanceKind.customerOwes => receivable,
    BalanceKind.youOweSupplier => payable,
    BalanceKind.customerAdvance || BalanceKind.supplierAdvance => advance,
    BalanceKind.settled => settled,
  };

  /// Canonical icon for a [PaymentMethod].
  static IconData forPaymentMethod(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => cash,
    PaymentMethod.upi => upi,
    PaymentMethod.bankTransfer => bank,
    PaymentMethod.cheque || PaymentMethod.other => rupee,
  };

  /// Canonical icon for a [TransactionType].
  static IconData forTransaction(TransactionType type) => switch (type) {
    TransactionType.openingBalance => openingBalance,
    TransactionType.customerCredit => creditGiven,
    TransactionType.customerPayment ||
    TransactionType.supplierRefund => moneyIn,
    TransactionType.supplierPurchase => supplierPurchase,
    TransactionType.supplierPayment ||
    TransactionType.customerRefund => moneyOut,
    TransactionType.expense => expense,
    TransactionType.transactionReversal => reversal,
    TransactionType.cashAdjustment ||
    TransactionType.bankAdjustment ||
    TransactionType.partyAdjustment => cashBook,
    TransactionType.customerSalesReturn ||
    TransactionType.supplierPurchaseReturn => reversal,
  };

  /// Distinct, intuitive icon for Kirana shop expense categories.
  static IconData forExpenseCategory(String categoryName) {
    final key = categoryName.trim().toLowerCase();
    if (key.contains('rent')) return home;
    if (key.contains('electric') || key.contains('power')) return electricity;
    if (key.contains('transport') || key.contains('delivery')) return supplier;
    if (key.contains('packag') || key.contains('bag')) return box;
    if (key.contains('staff') ||
        key.contains('wage') ||
        key.contains('salary')) {
      return customer;
    }
    if (key.contains('maint') || key.contains('repair')) return maintenance;
    if (key.contains('tea') || key.contains('snack') || key.contains('food')) {
      return coffee;
    }
    return expense;
  }

  /// Curated medallion tint for each Kirana expense category.
  static Color expenseCategoryTint(
    String categoryName,
    Brightness brightness,
  ) {
    final isLight = brightness == Brightness.light;
    final key = categoryName.trim().toLowerCase();
    if (key.contains('rent')) {
      return isLight ? const Color(0xFF005CE6) : const Color(0xFF60A5FA);
    }
    if (key.contains('electric') || key.contains('power')) {
      return isLight ? const Color(0xFFA14807) : const Color(0xFFFBBF24);
    }
    if (key.contains('transport') || key.contains('delivery')) {
      return isLight ? const Color(0xFF047857) : const Color(0xFF34D399);
    }
    if (key.contains('packag') || key.contains('bag')) {
      return isLight ? const Color(0xFF4338CA) : const Color(0xFFA5B4FC);
    }
    if (key.contains('staff') ||
        key.contains('wage') ||
        key.contains('salary')) {
      return isLight ? const Color(0xFF0E7490) : const Color(0xFF22D3EE);
    }
    if (key.contains('maint') || key.contains('repair')) {
      return isLight ? const Color(0xFFC81E3E) : const Color(0xFFFB7185);
    }
    if (key.contains('tea') || key.contains('snack') || key.contains('food')) {
      return isLight ? const Color(0xFF9A3412) : const Color(0xFFFB923C);
    }
    return isLight ? const Color(0xFF475569) : const Color(0xFF94A3B8);
  }
}
