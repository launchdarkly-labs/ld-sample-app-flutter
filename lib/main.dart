// ToggleWear Mini: starting the app.
//
// What to look for in this file:
//   1. Reading the mobile key              -> mobileKey
//   2. Starting the SDK with a context     -> startLaunchDarkly()
//
// The flags are read in store.dart. The screen is in store_screen.dart.

import 'dart:async';

import 'package:launchdarkly_flutter_client_sdk/launchdarkly_flutter_client_sdk.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';
import 'store_screen.dart';

// The mobile key comes from the .env file. This command gives it to the app:
//   flutter run --dart-define-from-file=.env
const mobileKey = String.fromEnvironment('LD_MOBILE_KEY');

// The values the screen shows.
final store = Store();

void main() {
  // The SDK uses the device's storage, which needs this to be called first.
  WidgetsFlutterBinding.ensureInitialized();

  startLaunchDarkly();

  runApp(
    MaterialApp(
      title: 'ToggleWear Mini',
      debugShowCheckedModeBanner: false,
      home: StoreScreen(store: store),
    ),
  );
}

Future<void> startLaunchDarkly() async {
  if (mobileKey.isEmpty) {
    const message =
        'LD_MOBILE_KEY is not set. Add it to the .env file, and run the app with --dart-define-from-file=.env';
    debugPrint(message);
    store.message = message;
    return;
  }

  // AutoEnvAttributes can add details about the app and the device to
  // every context. It is off here so that LaunchDarkly sees exactly the
  // context built in buildContext().
  //
  // evaluationReasons asks LaunchDarkly to also send the reason for each
  // flag value. The SDK leaves reasons out unless you ask.
  final config = LDConfig(
    mobileKey,
    AutoEnvAttributes.disabled,
    dataSourceConfig: DataSourceConfig(evaluationReasons: true),
  );

  // Create one client for the life of the app. The first shopper (Guest)
  // is the context it starts with.
  final ldClient = LDClient(config, buildContext(shoppers[0]));

  // Listen for flag changes. This can be done before the client starts.
  store.observeFlags(ldClient);

  // Start the SDK. It opens a streaming connection to LaunchDarkly. We wait
  // up to 5 seconds for the first set of flag values. The "Shop as" menu is
  // locked during the wait.
  store.switching = true;
  try {
    await ldClient.start().timeout(const Duration(seconds: 5));
    debugPrint('LaunchDarkly SDK successfully initialized!');
  } on TimeoutException {
    debugPrint('LaunchDarkly SDK failed to initialize. Flags will use fallback values.');
  }
  store.switching = false;
  store.showEverything();
}
