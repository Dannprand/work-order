# Ciputra Hospital Helpdesk

Internal helpdesk and work order app (Flutter) for hospital staff: ICT tickets,
Building & Facility work orders, chat, and ICT equipment loans.

## Run

```
flutter pub get
flutter run
```

The app talks to the development server by default. Use another server or turn
on real-time updates with `--dart-define`:

```
flutter run --dart-define=API_BASE_URL=https://example.com/helpdesk --dart-define=REVERB_APP_KEY=...
```

Try it without a server, on fake data (`ict`, `building`, `admin` or `pemohon`):

```
flutter run -t test/demo_main.dart --dart-define=DEMO=ict
```

## Check

```
flutter analyze
flutter test
```
