// ToggleWear Mini: sample data and the LaunchDarkly calls.
//
// What to look for in this file:
//   1. Building a context                  -> buildContext()
//   2. Listening for flag changes          -> observeFlags()
//   3. Reading flag values                 -> showAnnouncement(), showEarlyAccess(), showProducts()
//   4. Switching to a different context    -> switchShopper()
//   5. Finding out why a flag has its value -> showFlags(), describeReason()
//   6. Sending a custom event              -> addToCart()

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:launchdarkly_flutter_client_sdk/launchdarkly_flutter_client_sdk.dart';

// ---------------------------------------------------------------------------
// Sample data
// ---------------------------------------------------------------------------

class Shopper {
  const Shopper({
    required this.key,
    required this.name,
    required this.role,
    required this.tier,
    required this.anonymous,
  });

  final String key;
  final String name;
  final String role;
  final String tier;
  final bool anonymous;
}

class Product {
  const Product({
    required this.name,
    required this.price,
    required this.image,
    required this.earlyAccess,
    this.memberPrice,
  });

  final String name;
  final int price; // whole US dollars
  final String image;
  final bool earlyAccess;
  final int? memberPrice; // null when there is no member price
}

// The people you can "shop as". The first one (Guest) starts selected.
const shoppers = [
  Shopper(key: 'guest', name: 'Guest', role: 'shopper', tier: 'none', anonymous: true),
  Shopper(key: 'alex-rivera', name: 'Alex Rivera', role: 'shopper', tier: 'gold', anonymous: false),
  Shopper(key: 'diane-whitaker', name: 'Diane Whitaker', role: 'shopper', tier: 'platinum', anonymous: false),
  Shopper(key: 'megan-caldwell', name: 'Megan Caldwell', role: 'beta', tier: 'none', anonymous: false),
  Shopper(key: 'chris-donovan', name: 'Chris Donovan', role: 'developer', tier: 'none', anonymous: false),
];

const allProducts = [
  Product(name: 'ToggleWear Hoodie', price: 68, image: 'hoodie.webp', earlyAccess: true),
  Product(name: 'ToggleWear Tee', price: 34, image: 'tee.webp', earlyAccess: true),
  Product(name: 'Bucket Hat', price: 34, image: 'bucket-hat.webp', earlyAccess: true),
  Product(name: 'Checkerboard Socks', price: 18, image: 'socks.webp', earlyAccess: true),
  Product(name: 'ToggleWear Cap', price: 32, image: 'cap.webp', earlyAccess: false),
  Product(name: 'Enamel Mug Set', price: 28, image: 'mugs.webp', earlyAccess: false),
  Product(name: 'Sticker Pack', price: 12, image: 'stickers.webp', earlyAccess: false),
  Product(name: 'Canvas Tote', price: 24, image: 'tote.webp', earlyAccess: false),
];

// ---------------------------------------------------------------------------
// LaunchDarkly
// ---------------------------------------------------------------------------

// A context tells LaunchDarkly who a flag is being evaluated for.
// Targeting rules match on its attributes (here: role and tier).
LDContext buildContext(Shopper shopper) {
  return LDContextBuilder()
      .kind('user', shopper.key)
      .name(shopper.name)
      .anonymous(shopper.anonymous)
      .setString('role', shopper.role)
      .setString('tier', shopper.tier)
      .build();
}

// The values the screen shows. The screen listens to this object, and
// notifyListeners() tells it to draw again. So the functions below only
// have to set the values and call it.
class Store extends ChangeNotifier {
  LDClient? _ldClient;

  Shopper shopper = shoppers[0];
  String? message; // a problem to show in the bar at the top

  String announcementOffer = 'free-shipping';
  bool earlyAccessDrop = false;
  bool memberPricing = false;
  List<Product> products = allProducts;

  String context = ''; // the current context, as JSON
  List<String> changeLog = []; // newest first
  List<String> eventLog = []; // newest first

  // The rows of the flag table: flag key, value, reason.
  List<(String, String, String)> flags = [
    ('announcementOffer', 'free-shipping', ''),
    ('earlyAccessDrop', 'false', ''),
    ('memberPricing', 'false', ''),
  ];

  // True while the "Shop as" menu is locked.
  bool get switching => _switching;
  bool _switching = false;
  set switching(bool value) {
    _switching = value;
    notifyListeners();
  }

  // The flag values we saw last, for the change log.
  final Map<String, LDValue> _lastValues = {};

  // Listen for flag changes. The SDK sends an event when someone changes a
  // flag in LaunchDarkly and the change affects the current context. The
  // event has the keys of the flags that changed.
  void observeFlags(LDClient ldClient) {
    _ldClient = ldClient;

    ldClient.flagChanges.listen((event) {
      if (event.keys.contains('announcementOffer')) showAnnouncement();
      if (event.keys.contains('earlyAccessDrop')) showEarlyAccess();
      if (event.keys.contains('memberPricing')) showProducts();
      showFlags();
      logChanges(event.keys);
    });
  }

  // Tell LaunchDarkly we are now a different shopper. The SDK fetches the
  // flag values for the new context, then we show them.
  Future<void> switchShopper(Shopper newShopper) async {
    final ldClient = _ldClient;
    if (ldClient == null) return;
    shopper = newShopper;

    // Lock the menu until this switch finishes. Two switches at the same
    // time could finish in the wrong order and show the wrong shopper.
    switching = true;

    try {
      // waitForNetworkResults waits for the values from LaunchDarkly, not
      // the ones the SDK saved the last time this shopper was used.
      await ldClient
          .identify(buildContext(newShopper), waitForNetworkResults: true)
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // If LaunchDarkly cannot be reached, identify() does not finish.
      // The flags then use their saved or fallback values.
      debugPrint('LaunchDarkly could not switch shoppers in 5 seconds.');
    }

    switching = false;
    showEverything();
  }

  void showEverything() {
    showAnnouncement();
    showEarlyAccess();
    showProducts();
    showContext();
    showFlags();
  }

  // --- Flag: announcementOffer (string) ------------------------------------

  void showAnnouncement() {
    // The second argument is the fallback value, used when the flag does
    // not exist or LaunchDarkly cannot be reached.
    announcementOffer = _ldClient?.stringVariation('announcementOffer', 'free-shipping') ?? 'free-shipping';
    notifyListeners();
  }

  // --- Flag: earlyAccessDrop (boolean) -------------------------------------

  void showEarlyAccess() {
    earlyAccessDrop = _ldClient?.boolVariation('earlyAccessDrop', false) ?? false;
    notifyListeners();
  }

  // --- Flag: memberPricing (boolean) ---------------------------------------

  void showProducts() {
    memberPricing = _ldClient?.boolVariation('memberPricing', false) ?? false;

    // Members pay 15% less.
    products = [
      for (final product in allProducts)
        Product(
          name: product.name,
          price: product.price,
          image: product.image,
          earlyAccess: product.earlyAccess,
          memberPrice: memberPricing ? (product.price * 0.85).round() : null,
        ),
    ];
    notifyListeners();
  }

  // --- Custom event: add-to-cart ------------------------------------------

  // Sends a custom event to LaunchDarkly. Metrics count these events, so
  // you can measure what a flag change does to your shoppers.
  void addToCart(String product) {
    final ldClient = _ldClient;
    if (ldClient == null) return;

    // "add-to-cart" is the event key. A metric in LaunchDarkly listens for
    // this key. The data is optional and can be any JSON.
    ldClient.track('add-to-cart', data: LDValue.buildObject().addString('product', product).build());

    eventLog.insert(0, '${timeNow()}  add-to-cart: $product');
    notifyListeners();
  }

  // --- "What LaunchDarkly sees" panel --------------------------------------

  void showContext() {
    // The same fields that buildContext() puts in the context.
    context = const JsonEncoder.withIndent('  ').convert({
      'kind': 'user',
      'key': shopper.key,
      'name': shopper.name,
      'anonymous': shopper.anonymous,
      'role': shopper.role,
      'tier': shopper.tier,
    });
    notifyListeners();
  }

  void showFlags() {
    final ldClient = _ldClient;
    if (ldClient == null) return;

    // boolVariation() gives only the value. boolVariationDetail() also
    // gives the reason for the value, such as which rule matched.
    final announcementOffer = ldClient.stringVariationDetail('announcementOffer', 'free-shipping');
    final earlyAccessDrop = ldClient.boolVariationDetail('earlyAccessDrop', false);
    final memberPricing = ldClient.boolVariationDetail('memberPricing', false);

    flags = [
      ('announcementOffer', announcementOffer.value, describeReason(announcementOffer.reason)),
      ('earlyAccessDrop', '${earlyAccessDrop.value}', describeReason(earlyAccessDrop.reason)),
      ('memberPricing', '${memberPricing.value}', describeReason(memberPricing.reason)),
    ];
    notifyListeners();
  }

  // The event does not say what a flag's value was before, so we remember
  // the last value of each flag ourselves.
  void logChanges(List<String> flagKeys) {
    final ldClient = _ldClient;
    if (ldClient == null) return;
    final values = ldClient.allFlags();
    final time = timeNow();

    for (final key in [...flagKeys]..sort()) {
      final value = values[key] ?? LDValue.ofNull();
      final previous = _lastValues[key];
      _lastValues[key] = value;

      // The first value of a flag is not a change, and a switch can report
      // a flag whose value is the same as before.
      if (previous == null || previous == value) continue;
      changeLog.insert(0, '$time  $key: ${describe(previous)} → ${describe(value)}');
    }
    notifyListeners();
  }
}

// A reason has a kind, and a ruleIndex or an errorKind when they apply.
// The kinds you will see most are:
//   OFF          the flag is off
//   FALLTHROUGH  the flag is on, and no rule matched: the default rule
//   RULE_MATCH   a targeting rule matched
//   ERROR        the flag could not be evaluated, so you got the fallback
String describeReason(LDEvaluationReason? reason) {
  if (reason == null) return '';
  if (reason.kind == LDKind.ruleMatch) return 'RULE_MATCH (rule ${reason.ruleIndex! + 1})';
  if (reason.kind == LDKind.error) return 'ERROR (${reason.errorKind})';
  return '${reason.kind}';
}

// The time for a log line, such as 14:05:09.
String timeNow() {
  final now = DateTime.now();
  return [now.hour, now.minute, now.second].map((part) => part.toString().padLeft(2, '0')).join(':');
}

// Flag values arrive as LDValue, which can hold any JSON type.
String describe(LDValue value) {
  return value.type == LDValueType.string ? value.stringValue() : jsonEncode(value.toDynamic());
}
