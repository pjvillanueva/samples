# Compass take-home

## What I did

I added an integration test for the booking flow starting logged out: login → search → pick a destination → confirm activities → check the trip shows up on Home.

I also fixed two small things I hit while doing that:

1. In `app_server_data_test.dart` the guests/submit keys were wrong (`add_guests` / `submit_button` instead of `add-guests` / `submit-button`), so those taps never hit the real widgets.
2. Home wasn’t refreshing after you create a booking. `HomeViewModel` only loaded once, so the new trip didn’t show until something remounted the screen. I made Home reload when you’re back on `/`.

## How to run the test

From `compass_app/app`:

```bash
cd compass_app/app
flutter test integration_test/booking_happy_path_test.dart -d windows
```

You should see one passing test: `login, build itinerary, and see booking on Home`.

Run this file on its own (not the whole `integration_test/` folder — that hits a known Flutter issue). Prefer a desktop device so the harness runs on the host. On Mac/Linux you can drop `-d windows` or point at your desktop target.

---

## Part 2 — How the app actually works

### One action through the layers

I traced tapping a destination on the results screen.

The card calls `viewModel.updateItineraryConfig.execute(destination.ref)`. The view model reads the current itinerary from `ItineraryConfigRepository`, writes the destination (and clears activities), then the screen listens for the command finishing and does `context.go` to activities.

The draft trip lives in `ItineraryConfigRepositoryMemory`. The destination list itself was loaded earlier from `DestinationRepository` — either local JSON via `LocalDataService`, or HTTP via `ApiClient`, depending on which provider list you booted.

Creating the booking is the same idea further along: confirm activities → booking route kicks off `BookingCreateUseCase` → `BookingRepository.createBooking` → Home reads the list with `getBookingsList()`.

### Routing and the auth gate

GoRouter is set up with `refreshListenable: authRepository` and a `_redirect` that sends you to `/login` if you’re not authenticated, or off `/login` to `/` if you are.

That only works if auth actually notifies. Remote auth does (`notifyListeners` after login/logout), so logout doesn’t need its own `context.go` — the redirect handles it. Local/dev auth (`AuthRepositoryDev`) always says you’re logged in and never notifies, so in development the gate basically isn’t there. That surprised me relative to the docs.

### Data boundary

Repositories are abstract. `providersLocal` and `providersRemote` swap the implementations. UI code only sees the interfaces, which is why you can plug in fakes or a different provider list for tests without touching screens.

### If I owned this

I’d keep the Home reload (or something equivalent). Loading bookings only in `initState` is easy to miss when you navigate away, create something, and come back. Same general smell as creating a booking as a side effect inside a GoRoute `builder` — it works in the happy path and gets weird under remounts.

---

## Part 3 — Why I wrote the test this way

I stuck to stock `integration_test` and the same pump/finder/`ValueKey` style as the existing tests.

Plain `providersLocal` can’t start logged out because of `AuthRepositoryDev`. The remote test path that starts a Dart server with `Process.start('dart', ...)` failed on my Windows machine — `dart` wasn’t on the path inside the Flutter test process. In real CI I’d fix that or start the server from a host script.

What I did instead: local JSON repositories + the existing `FakeAuthRepository`. It starts logged out, notifies on login, so the real GoRouter redirect runs, and the booking flow still goes through the real local data layer. No server needed.

I wouldn’t reach for Patrol here. Fine later for native permissions or flaky device finders, but overkill for this flow.

---

## Part 4 — Reflection

**Hardest part to understand?** That local DI quietly turns off the auth gate. The routing code looks like auth always matters; `AuthRepositoryDev` says otherwise. I figured it out by reading that class next to `router.dart`.

**First thing I’d change if I owned it for a year?** Make Home reliably refresh after mutations, and stop relying on route-builder side effects for booking create. Also make local auth either behave like production (notify) or clearly document that the gate is off.

**Three questions I’d ask the team:**

1. Do we always want CI to cover the auth gate (fake or remote), or is local-only enough day to day?
2. Is creating a booking supposed to be a route entry side effect, or an explicit user action?
3. What’s the supported runner for integration tests in CI — desktop, emulator, both?
