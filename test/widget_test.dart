import 'package:flutter_test/flutter_test.dart';
import 'package:project/data/models/user_model.dart';
import 'package:project/data/repositories/auth_repository.dart';
import 'package:project/data/repositories/user_repository.dart';
import 'package:project/main.dart';
import 'package:project/presentation/providers/user_provider.dart';

void main() {
  group('UserProvider', () {
    late InMemoryUserRepository repository;
    late UserProvider provider;

    setUp(() {
      repository = InMemoryUserRepository();
      provider = UserProvider(userRepository: repository);
    });

    tearDown(() {
      provider.dispose();
    });

    test('loads initial page and lazily fetches more users', () async {
      await provider.loadInitialUsers();

      expect(provider.users.length, 10);
      expect(provider.hasMore, isTrue);

      await provider.loadMoreUsers();

      expect(provider.users.length, 18);
      expect(provider.hasMore, isFalse);
    });

    test('searches users by starting letters of name words or phone number',
        () async {
      await provider.applySearch('m');
      final names = provider.users.map((u) => u.name).toList();
      expect(names, containsAll(['Martin Dokidis', 'Nolan Mango']));
      expect(names, isNot(contains('Ruben Workman')));

      await provider.applySearch('9876543214');
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Anika Saris');
    });

    test('filters users by age category (Older > 60, Younger < 60)', () async {
      await provider.setSortFilter(AgeCategoryFilter.older);
      expect(provider.users, isNotEmpty);
      expect(provider.users.every((u) => u.age > 60), isTrue);

      await provider.setSortFilter(AgeCategoryFilter.younger);
      expect(provider.users, isNotEmpty);
      expect(provider.users.every((u) => u.age < 60), isTrue);
    });

    test('adds a new user and refreshes list', () async {
      await provider.loadInitialUsers();
      final saved = await provider.addUser(
        name: 'Sam Curren',
        phoneNumber: '+91 9998887776',
        age: 43,
      );

      expect(saved, isTrue);
      expect(provider.users.first.name, 'Sam Curren');
      expect(provider.users.first.phoneNumber, '+91 9998887776');
      expect(provider.users.first.age, 43);
    });
  });

  testWidgets('LoginScreen renders Total-X branding and Google sign-in button',
      (tester) async {
    await tester.pumpWidget(
      TotalXApp(
        authRepository: LocalDemoAuthRepository(),
        userRepository: InMemoryUserRepository(),
      ),
    );

    expect(find.text('Login or create an Account'), findsOneWidget);
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('TOTAL-X'), findsOneWidget);
    expect(find.text('Continue With Google'), findsOneWidget);
  });
}
