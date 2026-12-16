# LaunchDarkly Sample App for Flutter (Dart)

ToggleWear Mini is a one-screen swag store that shows how to use LaunchDarkly
feature flags and targeting. It is a Flutter app written in Dart, for iOS and
Android. There is no server code.

It is meant for learning, so the code is short and uses the simplest form of
each SDK call.

<p>
  <img src="docs/screenshot-store.jpg" width="270" alt="The ToggleWear Mini store on a phone, shopping as Alex Rivera">
  <img src="docs/screenshot-under-the-hood.jpg" width="270" alt="The Under the hood section, with the context, the flags and the two logs">
</p>

## What it shows

| Flag key            | Type    | Evaluated in | What it does                                  |
| ------------------- | ------- | ------------ | --------------------------------------------- |
| `announcementOffer` | String  | App (Dart)   | Picks the message in the bar at the top       |
| `earlyAccessDrop`   | Boolean | App (Dart)   | Shows or hides the "Early access" section     |
| `memberPricing`     | Boolean | App (Dart)   | Adds a 15% member discount to product prices  |

Use the **Shop as** menu to switch between five shoppers. Each shopper is a
LaunchDarkly context with a `role` and a `tier`. Segments group the shoppers
by those attributes, and the flags target the segments.

| Shopper        | Context key      | `role`      | `tier`     | Segment          |
| -------------- | ---------------- | ----------- | ---------- | ---------------- |
| Guest          | `guest`          | `shopper`   | `none`     | none             |
| Alex Rivera    | `alex-rivera`    | `shopper`   | `gold`     | Gold Members     |
| Diane Whitaker | `diane-whitaker` | `shopper`   | `platinum` | Platinum Members |
| Megan Caldwell | `megan-caldwell` | `beta`      | `none`     | Beta Testers     |
| Chris Donovan  | `chris-donovan`  | `developer` | `none`     | Developers       |

The screen updates as soon as you change a flag in LaunchDarkly. There is
no need to restart the app.

The **Under the hood** section at the bottom of the screen shows two more
things:

* **Reason**: why each flag has its value for the current shopper. For
  example, `RULE_MATCH (rule 1)` means the first targeting rule matched, and
  `FALLTHROUGH` means no rule matched, so the default rule was used.
* **Custom event log**: each **Add to cart** button sends a custom event
  named `add-to-cart` to LaunchDarkly. Metrics count custom events, so you
  can measure what a flag change does.

## Where to look in the code

The Dart files are in the `lib` folder.

| To learn how to...              | Look at                                                   |
| ------------------------------- | --------------------------------------------------------- |
| Start the Flutter SDK           | `startLaunchDarkly()` in `main.dart`                      |
| Build a context                 | `buildContext()` in `store.dart`                          |
| Listen for flag changes         | `observeFlags()` in `store.dart`                          |
| Evaluate a flag                 | `showAnnouncement()` and `showProducts()` in `store.dart` |
| Get the reason for a flag value | `showFlags()` and `describeReason()` in `store.dart`      |
| Send a custom event             | `addToCart()` in `store.dart`                             |
| Switch to a different context   | `switchShopper()` in `store.dart`                         |

`store_screen.dart` is the screen. It has no LaunchDarkly calls. It shows
the values in the `Store`, and Flutter draws it again when they change.

### A note on listeners

The Flutter SDK has flag change listeners, and this app uses them
(`ldClient.flagChanges.listen(...)`). The listener reads the changed flags
again and updates the `Store`.

### A note on evaluating flags in the app

All three flags are evaluated in the app, on the phone. That is fine for a
sample. In a real store, a flag that changes prices is evaluated on a
server. The other ToggleWear Mini samples, such as
[the Node.js sample](https://github.com/launchdarkly-labs/ld-sample-app-node),
show how.

## Requirements

* [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or higher
* For Android: Android Studio, and an emulator or a phone
* For iOS: a Mac with Xcode, and a simulator or an iPhone
* A LaunchDarkly account. A free trial or Developer plan is enough.

To check your setup:

```
flutter doctor
```

## LaunchDarkly setup

There are two ways to do this. Choose one.

### The quick way: run the setup script

The script creates the segments, the flags, their targeting rules and the
metric for you, and writes your mobile key to the `.env` file. It needs
Python 3 and nothing else. To check that you have it, run
`python3 --version`.

1. In LaunchDarkly, open **Account settings**, then **Authorization**, and
   create an API access token with the **Writer** role. Copy the token.
2. Clone this repo and run the script from the project folder:

```
git clone https://github.com/launchdarkly-labs/ld-sample-app-flutter.git
cd ld-sample-app-flutter
python3 scripts/setup_launchdarkly.py
```

The script asks for the token. It creates a project named
**ToggleWear Mini** and uses its **Test** environment. To use a project you
already have, add `--project your-project-key`. The script then uses the
environment with the key `test`. If your project does not have one, also add
`--environment your-environment-key`.

It is safe to run the script again. It leaves alone anything that already
exists. If the flags were made for another ToggleWear Mini sample, it only
turns on **SDKs using Mobile key** for them, so this app can see them.

When it is done, skip to [Run](#run).

### The manual way

Do all of these steps in one project and one environment, for example the
**Test** environment of a new project. Segments and flag rules belong to an
environment, so use the mobile key from that same environment later.

#### 1. Create four segments

In **Segments**, choose **Create segment**, then **Rule-based segment**.
Give each segment one rule. Leave the context kind as `user`.

| Name             | Key                | Rule                               |
| ---------------- | ------------------ | ---------------------------------- |
| Developers       | `developers`       | `role` is one of `developer`       |
| Beta Testers     | `beta-testers`     | `role` is one of `beta`            |
| Gold Members     | `gold-members`     | `tier` is one of `gold`            |
| Platinum Members | `platinum-members` | `tier` is one of `platinum`        |

`role` and `tier` will not appear in the attribute menu until the app has
run once. Type the name and choose to add it.

#### 2. Create three flags

In **Flags**, choose **Create flag**. For every flag:

* Use the exact key shown. LaunchDarkly suggests a key based on the name, so
  edit the key before you save. Keys cannot be changed later.
* Check **SDKs using Mobile key** under *Client-side SDK availability*.
  Without it, the app cannot see the flag.

**Announcement Offer**

| Setting    | Value                                                     |
| ---------- | --------------------------------------------------------- |
| Key        | `announcementOffer`                                       |
| Type       | String                                                    |
| Variations | `free-shipping`, `first-order-discount`, `member-message` |

**Early Access Drop**

| Setting    | Value             |
| ---------- | ----------------- |
| Key        | `earlyAccessDrop` |
| Type       | Boolean           |
| Variations | `true`, `false`   |

**Member Pricing**

| Setting    | Value           |
| ---------- | --------------- |
| Key        | `memberPricing` |
| Type       | Boolean         |
| Variations | `true`, `false` |

#### 3. Add targeting rules

Open each flag, add the rule, set the default rule, turn the flag **On**,
then choose **Review and save**.

| Flag                | Rule                                                                           | Default rule            | When off                |
| ------------------- | ------------------------------------------------------------------------------ | ----------------------- | ----------------------- |
| `announcementOffer` | Context is in segment Gold Members or Platinum Members: serve `member-message` | serve `free-shipping`   | serve `free-shipping`   |
| `earlyAccessDrop`   | Context is in segment Beta Testers or Developers: serve `true`                 | serve `false`           | serve `false`           |
| `memberPricing`     | Context is in segment Gold Members or Platinum Members: serve `true`           | serve `false`           | serve `false`           |

The `first-order-discount` variation is not used by a rule. It is there for
you to try: make it the default rule and watch the bar change.

The app still runs if a flag is missing. It uses the fallback value in the
code instead.

#### 4. Create a metric

This step is optional. The app sends the `add-to-cart` event with or
without a metric. The metric is what counts the events in LaunchDarkly.

In **Metrics**, choose **Create metric**.

| Setting    | Value         |
| ---------- | ------------- |
| Name       | Add to cart   |
| Key        | `add-to-cart` |
| Event kind | Custom        |
| Event key  | `add-to-cart` |

#### 5. Copy your mobile key

Choose the project and environment you used above. Open the environment's
keys (press Cmd+K or Ctrl+K and search for "copy SDK key") and copy the
**Mobile key**. It starts with `mob-`.

Do not use the SDK key. It is a secret for server apps.

## App setup

If you ran the setup script, this is already done. Skip to [Run](#run).

Clone this repo locally

```
git clone https://github.com/launchdarkly-labs/ld-sample-app-flutter.git
cd ld-sample-app-flutter
```

Add your LaunchDarkly mobile key

Copy `.env.example` to `.env`:

```
cp .env.example .env
```

In the `.env` file, replace the fake key with your mobile key:

```
LD_MOBILE_KEY=mob-your-mobile-key
```

The `.env` file is in `.gitignore`, so your key will not be committed.

## Run

Start an Android emulator or an iOS simulator, or connect a phone. Then run
the app from the project folder:

```
flutter run --dart-define-from-file=.env
```

`--dart-define-from-file=.env` gives the app the mobile key from the `.env`
file. The first build takes a few minutes.

The app opens on the emulator, simulator or phone. In the terminal you will
see a line that ends with:

```
LaunchDarkly SDK successfully initialized!
```

If you change a Dart file, press `r` in the terminal to load the change. If
you change `.env`, stop the app and run it again.

Press `q` in the terminal to stop the app.

## Try it

1. Choose **Megan Caldwell** in the **Shop as** menu. The Early access
   section appears, because she is in the Beta Testers segment.
2. Choose **Alex Rivera**. The announcement changes and prices show a member
   discount, because he is in the Gold Members segment.
3. In LaunchDarkly, change the default rule of `announcementOffer` to serve
   `first-order-discount` and save. Watch the bar change for the Guest
   shopper and a new line appear in the **Change listener log**, at the
   bottom of the screen.
4. Choose **Alex Rivera** again and look at the **Reason** column. It says
   `RULE_MATCH (rule 1)` for `memberPricing`, because the flag's first rule
   matched. In LaunchDarkly, turn `memberPricing` off and save. The reason
   changes to `OFF`. Turn the flag on again when you are done.
5. Choose **Add to cart** on any product. A new line appears in the
   **Custom event log**. The app sent an `add-to-cart` event to
   LaunchDarkly for the current shopper.

The change listener log also gets new lines when you switch shoppers. The
listeners run whenever a flag value changes for the current context,
whatever the cause.

## Guarded rollout

A guarded rollout releases a change to a few people at a time, watches a
metric, and rolls the change back if the metric gets worse. You can see
one work with this sample: release the early access drop to everyone, and
let LaunchDarkly watch the `add-to-cart` metric.

One person who clicks through the store is not enough traffic for that.
The [`traffic`](traffic) folder has a generator that plays the part of
thousands of shoppers. It needs Python 3.10 or later.

```sh
python3 -m venv traffic/.venv
traffic/.venv/bin/pip install --requirement traffic/requirements.txt
LD_SDK_KEY=<your SDK key> traffic/.venv/bin/python traffic/generate.py
```

This sample has no SDK key, because the app does not need one. The
generator does. Copy the **SDK key** of your environment from
**Project settings**, then **Environments**, in LaunchDarkly, and set it
as `LD_SDK_KEY` when you run the last command.

Then start a guarded rollout on the default rule of the `earlyAccessDrop`
flag, with **Add to cart** as the metric to monitor. Run the generator
with `--mode regression` to see LaunchDarkly find the problem and roll the
flag back.

[traffic/README.md](traffic/README.md) has every step. Guarded rollouts
are available on select LaunchDarkly plans.

## Troubleshooting

| Problem                                      | Fix                                                                                                     |
| -------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| The setup script says `CERTIFICATE_VERIFY_FAILED` | Your Python cannot check web certificates. This happens with Python from python.org on macOS. Open the Python folder in **Applications** and run **Install Certificates.command**, or run the script with `/usr/bin/python3`. |
| The bar at the top says `LD_MOBILE_KEY is not set` | The app was run without `--dart-define-from-file=.env`, or the `.env` file has no key. Add your mobile key to `.env`, and run the app again with the full command. |
| `LaunchDarkly SDK failed to initialize`      | The mobile key is wrong, or the emulator has no internet. Copy the key again. Make sure it is the mobile key, not the SDK key or client-side ID. |
| `Did not find the file passed to "--dart-define-from-file". Path: .env` | The `.env` file is missing. Copy `.env.example` to `.env` and add your mobile key. |
| A flag never changes in the app              | Check **SDKs using Mobile key** on that flag, and check the flag key matches exactly.                   |
| Switching shoppers changes nothing           | Check the flag is **On** and the segments are in the same environment as your mobile key.               |

Enjoy!
