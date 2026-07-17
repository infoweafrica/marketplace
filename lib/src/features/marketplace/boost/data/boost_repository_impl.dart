import '../../payments/domain/entities/payment.dart';
import '../../payments/domain/repositories/payment_repository.dart';
import '../domain/entities/boost.dart';
import 'boost_datasource.dart';
import 'boost_repository.dart';

class BoostRepositoryImpl implements BoostRepository {
  final BoostDataSource _dataSource;
  final PaymentRepository _paymentRepository;

  BoostRepositoryImpl(this._dataSource, this._paymentRepository);

  @override
  Future<Boost> createBoost(Boost boost, {required String phoneNumber}) async {
    // 1. Create boost record in Supabase (pending payment)
    final created = await _dataSource.createBoost(boost);

    // 2. Process payment via PayChangu. referenceType: 'boost' avoids the
    // foreign key on payments.order_id, which only accepts real orders —
    // this used to pass the boost's own id as orderId, which would have
    // failed at insert time since that id never exists in the orders table.
    final paymentResult = await _paymentRepository.initiatePayment(
      PaymentRequest(
        referenceType: 'boost',
        referenceId: created.id,
        amount: created.amount,
        currency: created.currency,
        phoneNumber: phoneNumber,
        provider: PaymentProvider.paychangu,
        description:
            '${created.packageType.label} for ${created.targetType.displayName}',
      ),
    );

    // 3. If payment successful, activate the boost
    if (paymentResult.success) {
      await _dataSource.activateBoost(created.id);
    }

    return created;
  }

  @override
  Future<void> activateBoost(String boostId) async {
    await _dataSource.activateBoost(boostId);
  }

  @override
  Future<Boost?> getActiveBoost(
    BoostTargetType targetType,
    String targetId,
  ) async {
    return _dataSource.getActiveBoostForTarget(
      targetType: targetType,
      targetId: targetId,
    );
  }

  @override
  Future<List<Boost>> getActiveBoosts({int limit = 50, int offset = 0}) async {
    return _dataSource.getActiveBoosts(limit: limit, offset: offset);
  }

  @override
  Future<List<Boost>> getUserBoosts(String userId) async {
    return _dataSource.getUserBoosts(userId);
  }

  @override
  Future<int> getActiveBoostCount(String userId) async {
    return _dataSource.getActiveBoostCount(userId);
  }
}
