import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/escrow_transaction.dart';

/// Escrow State — all active + pending transactions
class EscrowState {
  final List<EscrowTransaction> asBuyer;
  final List<EscrowTransaction> asSeller;
  final bool isLoading;
  final String? error;

  const EscrowState({
    this.asBuyer = const [],
    this.asSeller = const [],
    this.isLoading = false,
    this.error,
  });

  EscrowState copyWith({
    List<EscrowTransaction>? asBuyer,
    List<EscrowTransaction>? asSeller,
    bool? isLoading,
    String? error,
  }) {
    return EscrowState(
      asBuyer: asBuyer ?? this.asBuyer,
      asSeller: asSeller ?? this.asSeller,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Escrow Provider — manages the complete 3-step secure payment flow.
///
/// STEP 1: Buyer initiates payment → funds held by WeAfrica
/// STEP 2: Seller marks item as delivered → buyer notified
/// STEP 3: Buyer confirms receipt → funds released to seller
class EscrowNotifier extends StateNotifier<EscrowState> {
  final SupabaseDatabaseDataSource _db;

  EscrowNotifier(this._db) : super(const EscrowState());

  Future<void> loadTransactions(String userId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final asBuyer = await _db.fetch(
        'escrow_transactions',
        filters: {'buyer_id': 'eq.$userId'},
        orderBy: 'created_at.desc',
        limit: 50,
      );
      final asSeller = await _db.fetch(
        'escrow_transactions',
        filters: {'seller_id': 'eq.$userId'},
        orderBy: 'created_at.desc',
        limit: 50,
      );
      state = state.copyWith(
        asBuyer: asBuyer.map((e) => EscrowTransaction.fromJson(e)).toList(),
        asSeller: asSeller.map((e) => EscrowTransaction.fromJson(e)).toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<EscrowTransaction?> initiateEscrow({
    required String listingId,
    required String listingTitle,
    required String buyerId,
    required String sellerId,
    required double amount,
    String currency = 'MWK',
  }) async {
    try {
      final result = await _db.insert('escrow_transactions', {
        'listing_id': listingId,
        'listing_title': listingTitle,
        'buyer_id': buyerId,
        'seller_id': sellerId,
        'amount': amount,
        'currency': currency,
        'status': EscrowStatus.pendingBuyerPayment.name,
        'expires_at': DateTime.now().add(const Duration(hours: 72)).toIso8601String(),
      });
      final tx = EscrowTransaction.fromJson(result);
      state = state.copyWith(asBuyer: [tx, ...state.asBuyer]);
      return tx;
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
      return null;
    }
  }

  Future<void> confirmFundsHeld({
    required String escrowId,
    required String paymentProvider,
    required String paymentReference,
  }) async {
    try {
      await _db.update('escrow_transactions', escrowId, {
        'status': EscrowStatus.fundsHeld.name,
        'payment_provider': paymentProvider,
        'payment_reference': paymentReference,
        'funds_held_at': DateTime.now().toIso8601String(),
      });
      await _refreshTransaction(escrowId);
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  Future<void> markAsDelivered(String escrowId) async {
    try {
      await _db.update('escrow_transactions', escrowId, {
        'status': EscrowStatus.awaitingConfirmation.name,
        'delivered_at': DateTime.now().toIso8601String(),
      });
      await _refreshTransaction(escrowId);
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  Future<void> confirmReceipt(String escrowId) async {
    try {
      final now = DateTime.now().toIso8601String();
      await _db.update('escrow_transactions', escrowId, {
        'status': EscrowStatus.completed.name,
        'confirmed_at': now,
        'completed_at': now,
      });
      await _refreshTransaction(escrowId);
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  Future<void> raiseDispute({
    required String escrowId,
    required String raisedBy,
    required String reason,
  }) async {
    try {
      await _db.update('escrow_transactions', escrowId, {
        'status': EscrowStatus.disputed.name,
        'dispute_raised_by': raisedBy,
        'dispute_reason': reason,
        'dispute_raised_at': DateTime.now().toIso8601String(),
      });
      await _refreshTransaction(escrowId);
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  Future<void> resolveDispute({
    required String escrowId,
    required bool refundBuyer,
    required String resolutionNotes,
  }) async {
    final newStatus = refundBuyer ? EscrowStatus.resolvedBuyer : EscrowStatus.resolvedSeller;
    try {
      await _db.update('escrow_transactions', escrowId, {
        'status': newStatus.name,
        'resolution': newStatus.name,
        'resolution_notes': resolutionNotes,
        'completed_at': DateTime.now().toIso8601String(),
      });
      await _refreshTransaction(escrowId);
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  Future<void> _refreshTransaction(String escrowId) async {
    final result = await _db.fetch('escrow_transactions', filters: {'id': 'eq.$escrowId'}, limit: 1);
    if (result.isEmpty) return;
    final tx = EscrowTransaction.fromJson(result.first);
    final updatedBuyer = state.asBuyer.map((e) => e.id == escrowId ? tx : e).toList();
    final updatedSeller = state.asSeller.map((e) => e.id == escrowId ? tx : e).toList();
    state = state.copyWith(asBuyer: updatedBuyer, asSeller: updatedSeller);
  }
}

final escrowProvider = StateNotifierProvider<EscrowNotifier, EscrowState>((ref) {
  return EscrowNotifier(SupabaseDatabaseDataSource(dio: Dio()));
});