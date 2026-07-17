import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/constants/secrets.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../data/datasources/flutterwave_datasource.dart';
import '../../data/datasources/paychangu_datasource.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../domain/entities/payment.dart';
import '../../domain/repositories/payment_repository.dart';

// ──────────── Data sources ────────────

final dioProvider = Provider<Dio>((ref) => Dio());

final payChanguDataSourceProvider = Provider<PayChanguDataSource>((ref) {
  return PayChanguDataSource(
    dio: ref.watch(dioProvider),
    publicKey: Secrets.paychanguPublicKey,
  );
});

final flutterwaveDataSourceProvider = Provider<FlutterwaveDataSource>((ref) {
  return FlutterwaveDataSource(ref.watch(dioProvider));
});

final supabaseDatabaseProvider = Provider<SupabaseDatabaseDataSource>((ref) {
  return SupabaseDatabaseDataSource(dio: ref.watch(dioProvider));
});

// ──────────── Repository ────────────

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepositoryImpl(
    ref.watch(flutterwaveDataSourceProvider),
    ref.watch(payChanguDataSourceProvider),
    ref.watch(supabaseDatabaseProvider),
  );
});

// ──────────── State ────────────

class PaymentState {
  final bool isProcessing;
  final PaymentResult? result;
  final String? error;
  final PaymentProvider selectedProvider;

  const PaymentState({
    this.isProcessing = false,
    this.result,
    this.error,
    this.selectedProvider = PaymentProvider.paychangu,
  });

  PaymentState copyWith({
    bool? isProcessing,
    PaymentResult? result,
    String? error,
    PaymentProvider? selectedProvider,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return PaymentState(
      isProcessing: isProcessing ?? this.isProcessing,
      result: clearResult ? null : (result ?? this.result),
      error: clearError ? null : (error ?? this.error),
      selectedProvider: selectedProvider ?? this.selectedProvider,
    );
  }

  bool get hasSuccess => result?.success == true;
  bool get hasError => error != null;
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  final PaymentRepository _repository;

  PaymentNotifier(this._repository) : super(const PaymentState());

  void setProvider(PaymentProvider provider) {
    state = state.copyWith(selectedProvider: provider);
  }

  Future<void> initiatePayment(PaymentRequest request) async {
    state = state.copyWith(
      isProcessing: true,
      clearError: true,
      clearResult: true,
    );

    try {
      final result = await _repository.initiatePayment(request);
      if (result.success) {
        state = state.copyWith(isProcessing: false, result: result);
      } else {
        state = state.copyWith(
          isProcessing: false,
          error: result.message ?? 'Payment failed',
          result: result,
        );
      }
    } catch (e) {
      state = state.copyWith(isProcessing: false, error: userFacingMessage(e));
    }
  }

  Future<void> checkTransactionStatus(String transactionId) async {
    state = state.copyWith(isProcessing: true, clearError: true);

    try {
      final result = await _repository.checkTransactionStatus(transactionId);
      state = state.copyWith(isProcessing: false, result: result);

      if (!result.success) {
        state = state.copyWith(
          error: result.message ?? 'Transaction not successful',
        );
      }
    } catch (e) {
      state = state.copyWith(isProcessing: false, error: userFacingMessage(e));
    }
  }

  void reset() {
    state = const PaymentState();
  }
}

final paymentNotifierProvider =
    StateNotifierProvider.autoDispose<PaymentNotifier, PaymentState>((ref) {
      return PaymentNotifier(ref.watch(paymentRepositoryProvider));
    });

final paymentProviderProvider = Provider<PaymentProvider>(
  (ref) => ref.watch(paymentNotifierProvider).selectedProvider,
);
