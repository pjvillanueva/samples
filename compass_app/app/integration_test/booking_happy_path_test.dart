import 'package:compass_app/data/repositories/activity/activity_repository.dart';
import 'package:compass_app/data/repositories/activity/activity_repository_local.dart';
import 'package:compass_app/data/repositories/auth/auth_repository.dart';
import 'package:compass_app/data/repositories/booking/booking_repository.dart';
import 'package:compass_app/data/repositories/booking/booking_repository_local.dart';
import 'package:compass_app/data/repositories/continent/continent_repository.dart';
import 'package:compass_app/data/repositories/continent/continent_repository_local.dart';
import 'package:compass_app/data/repositories/destination/destination_repository.dart';
import 'package:compass_app/data/repositories/destination/destination_repository_local.dart';
import 'package:compass_app/data/repositories/itinerary_config/itinerary_config_repository.dart';
import 'package:compass_app/data/repositories/itinerary_config/itinerary_config_repository_memory.dart';
import 'package:compass_app/data/repositories/user/user_repository.dart';
import 'package:compass_app/data/repositories/user/user_repository_local.dart';
import 'package:compass_app/data/services/local/local_data_service.dart';
import 'package:compass_app/domain/use_cases/booking/booking_create_use_case.dart';
import 'package:compass_app/domain/use_cases/booking/booking_share_use_case.dart';
import 'package:compass_app/main.dart';
import 'package:compass_app/ui/activities/widgets/activities_screen.dart';
import 'package:compass_app/ui/auth/login/widgets/login_screen.dart';
import 'package:compass_app/ui/booking/widgets/booking_screen.dart';
import 'package:compass_app/ui/core/ui/custom_checkbox.dart';
import 'package:compass_app/ui/core/ui/home_button.dart';
import 'package:compass_app/ui/home/widgets/home_screen.dart';
import 'package:compass_app/ui/results/widgets/result_card.dart';
import 'package:compass_app/ui/results/widgets/results_screen.dart';
import 'package:compass_app/ui/search_form/widgets/search_form_guests.dart';
import 'package:compass_app/ui/search_form/widgets/search_form_screen.dart';
import 'package:compass_app/ui/search_form/widgets/search_form_submit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../testing/fakes/repositories/fake_auth_repository.dart';

List<SingleChildWidget> _providers() {
  return [
    ChangeNotifierProvider<AuthRepository>(
      create: (_) => FakeAuthRepository(),
    ),
    Provider.value(value: LocalDataService()),
    Provider(
      create: (context) =>
          DestinationRepositoryLocal(localDataService: context.read())
              as DestinationRepository,
    ),
    Provider(
      create: (context) =>
          ContinentRepositoryLocal(localDataService: context.read())
              as ContinentRepository,
    ),
    Provider(
      create: (context) =>
          ActivityRepositoryLocal(localDataService: context.read())
              as ActivityRepository,
    ),
    Provider(
      create: (context) =>
          BookingRepositoryLocal(localDataService: context.read())
              as BookingRepository,
    ),
    Provider.value(
      value: ItineraryConfigRepositoryMemory() as ItineraryConfigRepository,
    ),
    Provider(
      create: (context) =>
          UserRepositoryLocal(localDataService: context.read()) as UserRepository,
    ),
    Provider(
      lazy: true,
      create: (context) => BookingCreateUseCase(
        destinationRepository: context.read(),
        activityRepository: context.read(),
        bookingRepository: context.read(),
      ),
    ),
    Provider(
      lazy: true,
      create: (context) => BookingShareUseCase.withSharePlus(),
    ),
  ];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('booking happy path from logged out', () {
    testWidgets(
      'login, build itinerary, and see booking on Home',
      (tester) async {
        await tester.pumpWidget(
          MultiProvider(providers: _providers(), child: const MainApp()),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);

        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Sofie\'s Trips'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey(bookingButtonKey)));
        await tester.pumpAndSettle();

        expect(find.byType(SearchFormScreen), findsOneWidget);

        await tester.tap(find.text('Europe'), warnIfMissed: false);

        await tester.tap(find.text('Add Dates'));
        await tester.pumpAndSettle();
        final tomorrow = DateTime.now().add(const Duration(days: 1)).day;
        final nextDay = DateTime.now().add(const Duration(days: 2)).day;
        await tester.tap(find.text(tomorrow.toString()).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(nextDay.toString()).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey(addGuestsKey)),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey(searchFormSubmitButtonKey)));
        await tester.pumpAndSettle();

        expect(find.byType(ResultsScreen), findsOneWidget);

        await tester.tap(find.byType(ResultCard).first);
        await tester.pumpAndSettle();

        expect(find.byType(ActivitiesScreen), findsOneWidget);

        await tester.tap(find.byType(CustomCheckbox).first);
        await tester.pumpAndSettle();
        expect(find.text('1 selected'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey(confirmButtonKey)));
        await tester.pumpAndSettle();

        expect(find.byType(BookingScreen), findsOneWidget);
        expect(find.text('Amalfi Coast'), findsOneWidget);

        await tester.tap(find.byType(HomeButton).first);
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Amalfi Coast, Europe'), findsOneWidget);
      },
    );
  });
}
