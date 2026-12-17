import 'package:flutter_test/flutter_test.dart';
import 'package:project/data/models/user_model.dart';
import 'package:project/data/repositories/auth_repository.dart';
import 'package:project/data/repositories/user_repository.dart';
import 'package:project/main.dart';
import 'package:project/presentation/providers/user_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('UserProvider with LocalStorageUserRepository', () {
    late LocalStorageUserRepository repository;
    late UserProvider provider;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      repository = LocalStorageUserRepository();
      provider = UserProvider(userRepository: repository);
    });

    tearDown(() {
      provider.dispose();
    });

    test('starts empty with no static users and persists added users',
        () async {
      await provider.loadInitialUsers();
      expect(provider.users, isEmpty);

      final saved = await provider.addUser(
        name: 'Sam Curren',
        phoneNumber: '+91 9998887776',
        age: 43,
      );

      expect(saved, isTrue);
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Sam Curren');

      // Verify persistence in a fresh provider instance reading SharedPreferences.
      final freshProvider = UserProvider(
        userRepository: LocalStorageUserRepository(),
      );
      await freshProvider.loadInitialUsers();
      expect(freshProvider.users.length, 1);
      expect(freshProvider.users.first.name, 'Sam Curren');
      freshProvider.dispose();
    });

    test('loads initial page and lazily fetches more users', () async {
      for (var i = 1; i <= 15; i++) {
        await repository.addUser(
          UserModel(
            id: '',
            name: 'User $i',
            phoneNumber: '+91 90000000${i.toString().padLeft(2, '0')}',
            age: 20 + i,
            createdAt: DateTime.now(),
          ),
        );
      }

      await provider.loadInitialUsers();
      expect(provider.users.length, 10);
      expect(provider.hasMore, isTrue);

      await provider.loadMoreUsers();
      expect(provider.users.length, 15);
      expect(provider.hasMore, isFalse);
    });

    test('searches users by starting letters of name words or phone number',
        () async {
      await provider.addUser(
        name: 'Martin Dokidis',
        phoneNumber: '+91 9876543210',
        age: 34,
      );
      await provider.addUser(
        name: 'Nolan Mango',
        phoneNumber: '+91 9876543211',
        age: 66,
      );
      await provider.addUser(
        name: 'Ruben Workman',
        phoneNumber: '+91 9876543214',
        age: 45,
      );

      await provider.applySearch('m');
      final names = provider.users.map((u) => u.name).toList();
      expect(names, containsAll(['Martin Dokidis', 'Nolan Mango']));
      expect(names, isNot(contains('Ruben Workman')));

      await provider.applySearch('9876543214');
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Ruben Workman');
    });

    test('filters users by age category (Older > 60, Younger < 60)', () async {
      await provider.addUser(
        name: 'Senior User',
        phoneNumber: '+91 9111111111',
        age: 68,
      );
      await provider.addUser(
        name: 'Young User',
        phoneNumber: '+91 9222222222',
        age: 28,
      );

      await provider.setSortFilter(AgeCategoryFilter.older);
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Senior User');

      await provider.setSortFilter(AgeCategoryFilter.younger);
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Young User');
    });

    test('isolates stored users per signed-in Google account', () async {
      provider.setAccountScope('google-uid-1');
      await provider.addUser(
        name: 'Account One User',
        phoneNumber: '+91 9000000001',
        age: 30,
      );
      expect(provider.users.length, 1);

      provider.setAccountScope('google-uid-2');
      await provider.loadInitialUsers();
      expect(provider.users, isEmpty);

      provider.setAccountScope('google-uid-1');
      await provider.loadInitialUsers();
      expect(provider.users.length, 1);
      expect(provider.users.first.name, 'Account One User');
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
