import 'package:buyora/features/customer/checkout/checkout_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates distinct UUID-shaped idempotency request IDs', () {
    final first = CheckoutRepository.createRequestId();
    final second = CheckoutRepository.createRequestId();

    expect(
        first, matches(RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$')));
    expect(first, isNot(second));
  });
}
