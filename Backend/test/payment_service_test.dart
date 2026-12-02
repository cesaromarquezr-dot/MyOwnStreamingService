import 'package:test/test.dart';

import '../database/database.dart';
import '../models/account.dart';
import '../models/payment_session.dart';
import '../models/subscription.dart';
import '../services/mock_payment_processor.dart';
import '../services/payment_service.dart';
import '../services/subscription_service.dart';

void main() {
  test('development mock accepts any non-empty digit sequence', () async {
    final verifier = createMockPaymentProcessorVerifier();
    final now = DateTime.now();
    final payment = PaymentSession(
      id: 'payment-mock-test',
      accountId: 'payment-mock-test-account',
      plan: SubscriptionPlan.monthly,
      amount: 8,
      currency: 'USD',
      status: PaymentStatus.pending,
      createdAt: now,
    );

    final result = await verifier(payment, '7');

    expect(result.succeeded, isTrue);
    expect(result.transactionId, '7');
  });

  test('development mock rejects non-digit transaction IDs', () async {
    final verifier = createMockPaymentProcessorVerifier();
    final now = DateTime.now();
    final payment = PaymentSession(
      id: 'payment-mock-invalid-test',
      accountId: 'payment-mock-invalid-test-account',
      plan: SubscriptionPlan.monthly,
      amount: 8,
      currency: 'USD',
      status: PaymentStatus.pending,
      createdAt: now,
    );

    final result = await verifier(payment, 'not-a-digit-id');

    expect(result.succeeded, isFalse);
  });

  test('verification fails explicitly when no provider verifier is configured',
      () async {
    final database = Database.instance;
    final account = Account(
      id: 'payment-verification-test-account',
      username: 'payment-test',
      email: 'payment-test@example.test',
      passwordHash: 'password-hash',
      securityAnswerHash: 'answer-hash',
      profiles: const [],
    );
    database.saveAccount(account, persist: false);

    final service = PaymentService(
      database: database,
      subscriptionService: SubscriptionService(),
    );
    final payment = service.createPaymentSession(
      account: account,
      plan: SubscriptionPlan.monthly,
    );

    await expectLater(
      service.verifySuccessfulPayment(
        paymentId: payment.id,
        account: account,
        processorTransactionId: 'provider-transaction-123',
      ),
      throwsA(isA<PaymentVerificationUnavailableException>()),
    );
  });
}
