import 'package:password_guard/password_guard.dart';
import 'package:test/test.dart';

import '../database/database.dart';
import '../models/account.dart';
import '../models/subscription.dart';
import '../services/auth_service.dart';
import '../services/email_service.dart';
import '../services/subscription_service.dart';

void main() {
  test('login succeeds for an account with an inactive subscription', () async {
    const password = 'correct-horse-battery';
    final passwordHash = await PasswordGuard.hash(
      password: password,
      algorithm: PasswordAlgorithm.argon2id,
    );
    final now = DateTime.now().toUtc();
    final account = Account(
      id: 'inactive-login-test-account',
      username: 'inactive-login-test',
      email: 'inactive-login-test@example.test',
      passwordHash: passwordHash.hash,
      subscription: Subscription(
        id: 'inactive-login-test-subscription',
        plan: SubscriptionPlan.monthly,
        startedAt: now,
        expiresAt: now.add(const Duration(days: 30)),
        active: false,
      ),
    );
    final database = Database.instance;
    database.saveAccount(account, persist: false);
    final authService = AuthService(
      database: database,
      subscriptionService: SubscriptionService(),
      emailService: const EmailService(
        host: '',
        port: 465,
        username: '',
        password: '',
        from: '',
      ),
    );

    final result = await authService.login(
      login: account.email,
      password: password,
    );

    expect(result.token, isNotNull);
    expect(account.hasActiveSubscription, isFalse);
    expect(authService.accountFromToken(result.token!), same(account));
  });
}
