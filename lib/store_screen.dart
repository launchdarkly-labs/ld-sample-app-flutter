// ToggleWear Mini: the screen.
//
// These widgets only show the values in the Store. There are no LaunchDarkly
// calls in this file. The screen is drawn again each time the Store calls
// notifyListeners(), so it updates as soon as a flag changes.
//
// Each "Add to cart" button calls addToCart() in store.dart.

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';

// The colours of the ToggleWear web page.
const lime = Color(0xFFDDFF46);
const brandBlue = Color(0xFF405BFF);
const sky = Color(0xFF3DD6F5);
const ink = Color(0xFF191919);
const navBarColor = Color(0xFF101010);
const darkPanel = Color(0xFF2C2C2C);
const grayText = Color(0xFF6D6E71);
const mutedText = Color(0xFFA7A9AC);

// A fixed-width font: Menlo on iOS, and the system one on Android.
const mono = TextStyle(fontFamily: 'Menlo', fontFamilyFallback: ['monospace'], fontSize: 12, height: 1.35);

class StoreScreen extends StatelessWidget {
  StoreScreen({super.key, required this.store});

  final Store store;
  final bestSellersKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ink,
      // An empty app bar, only to make the status bar icons light.
      appBar: AppBar(toolbarHeight: 0, backgroundColor: ink, systemOverlayStyle: SystemUiOverlayStyle.light),
      body: SafeArea(
        // ListenableBuilder draws its contents again when the Store changes.
        child: ListenableBuilder(
          listenable: store,
          builder: (context, child) {
            return SingleChildScrollView(
              child: Column(
                spacing: 10,
                children: [
                  Column(
                    children: [
                      AnnouncementBar(store: store),
                      NavBar(store: store),
                      Hero(
                        shopSwag: () => Scrollable.ensureVisible(
                          bestSellersKey.currentContext!,
                          duration: const Duration(milliseconds: 400),
                        ),
                      ),
                    ],
                  ),

                  // Flag: earlyAccessDrop. The section is only shown when it is true.
                  if (store.earlyAccessDrop)
                    Panel(
                      key: const Key('early-access'),
                      background: lime,
                      children: [
                        const Eyebrow('Early access'),
                        const Heading('The new drop, before everyone else.'),
                        ProductGrid(
                          products: store.products.where((product) => product.earlyAccess).toList(),
                          addToCart: store.addToCart,
                        ),
                      ],
                    ),

                  // Flag: memberPricing. It decides whether products have a member price.
                  Panel(
                    key: bestSellersKey,
                    background: Colors.white,
                    children: [
                      const Heading('Best sellers'),
                      ProductGrid(products: store.products, addToCart: store.addToCart),
                    ],
                  ),

                  UnderTheHood(store: store),

                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'ToggleWear Mini is a LaunchDarkly sample app. Nothing here is really for sale.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: mutedText),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- Flag: announcementOffer (string) ---------------------------------------

class AnnouncementBar extends StatelessWidget {
  const AnnouncementBar({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    // What each value of the announcementOffer flag looks like on the screen.
    final text =
        store.message ??
        switch (store.announcementOffer) {
          'first-order-discount' => 'New customer, new perks: 10% off your first order. Use code WELCOME',
          'member-message' => 'Loyalty status: activated. Enjoy early access and member-only pricing.',
          _ => 'Free shipping on swag orders over \$75 USD',
        };
    final background = switch (store.announcementOffer) {
      'first-order-discount' => sky,
      'member-message' => brandBlue,
      _ => lime,
    };

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 36),
      alignment: Alignment.center,
      color: background,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Text(
        text,
        key: const Key('announcement'),
        textAlign: TextAlign.center,
        style: mono.copyWith(color: store.announcementOffer == 'member-message' ? Colors.white : ink),
      ),
    );
  }
}

// --- The "Shop as" menu -----------------------------------------------------

class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    const menuText = TextStyle(fontSize: 15, color: Colors.white);

    return Container(
      color: navBarColor,
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          SvgPicture.asset('assets/img/logo.svg', width: 22, height: 22, excludeFromSemantics: true),
          const SizedBox(width: 8),
          const Text(
            'ToggleWear',
            maxLines: 1,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const Spacer(),
          const Text('Shop as', style: TextStyle(fontSize: 15, color: mutedText)),
          const SizedBox(width: 10),
          PopupMenuButton<Shopper>(
            key: const Key('shopper-select'),
            // The menu is locked while a switch is running.
            enabled: !store.switching,
            color: darkPanel,
            itemBuilder: (context) => [
              for (final shopper in shoppers)
                PopupMenuItem(
                  value: shopper,
                  child: Text(shopper.name, style: menuText),
                ),
            ],
            // switchShopper() is in store.dart.
            onSelected: store.switchShopper,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Text(store.shopper.name, maxLines: 1, style: menuText),
                  const Icon(Icons.arrow_drop_down, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- The rest of the screen -------------------------------------------------

class Hero extends StatelessWidget {
  const Hero({super.key, required this.shopSwag});

  final VoidCallback shopSwag;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('LaunchDarkly swag'),
            Semantics(
              header: true,
              child: const Text(
                'Official swag for all Control Freaks.',
                style: TextStyle(fontSize: 36, height: 1.15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: shopSwag,
              style: FilledButton.styleFrom(
                backgroundColor: lime,
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Shop swag', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 40),
            ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Image.asset('assets/img/hero.webp', semanticLabel: 'A person wearing a black ToggleWear hoodie'),
            ),
          ],
        ),
      ),
    );
  }
}

// As many columns as fit, each at least 140 wide.
class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, required this.addToCart});

  final List<Product> products;
  final void Function(String product) addToCart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ((constraints.maxWidth + 20) / (140 + 20)).floor().clamp(1, products.length);
        final cardWidth = (constraints.maxWidth - 20 * (columns - 1)) / columns;

        return Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            for (final product in products)
              SizedBox(
                width: cardWidth,
                child: ProductCard(product: product, addToCart: addToCart),
              ),
          ],
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.addToCart});

  final Product product;
  final void Function(String product) addToCart;

  @override
  Widget build(BuildContext context) {
    const price = TextStyle(fontSize: 15);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Screen readers read the picture, name and price as one item.
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 400 / 568,
                  child: Image.asset('assets/img/${product.image}', fit: BoxFit.cover, excludeFromSemantics: true),
                ),
              ),
              const SizedBox(height: 4),
              Text(product.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              if (product.memberPrice != null) ...[
                Text.rich(
                  TextSpan(
                    style: price,
                    children: [
                      TextSpan(
                        text: '\$${product.price}',
                        style: const TextStyle(color: grayText, decoration: TextDecoration.lineThrough),
                      ),
                      TextSpan(text: ' \$${product.memberPrice} USD'),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                  decoration: BoxDecoration(color: brandBlue, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Member price', style: TextStyle(fontSize: 11, color: Colors.white)),
                ),
              ] else
                Text('\$${product.price} USD', style: price),
            ],
          ),
        ),
        const SizedBox(height: 6),
        OutlinedButton(
          // addToCart() is in store.dart.
          onPressed: () => addToCart(product.name),
          style: OutlinedButton.styleFrom(
            foregroundColor: ink,
            side: const BorderSide(color: ink),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Add to cart', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

// --- "What LaunchDarkly sees" panel -----------------------------------------

class UnderTheHood extends StatelessWidget {
  const UnderTheHood({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return Panel(
      background: darkPanel,
      children: [
        const Eyebrow('Under the hood'),
        const Heading('What LaunchDarkly sees'),

        const SubHeading('Context'),
        const SizedBox(height: 12),
        Text(store.context, key: const Key('context-view'), style: mono),
        const SizedBox(height: 32),

        const SubHeading('Flags'),
        const SizedBox(height: 12),
        const FlagRow('Flag key', 'Value', 'Reason', bold: true),
        for (final (flagKey, value, reason) in store.flags) FlagRow(flagKey, value, reason),
        const SizedBox(height: 32),

        const SubHeading('Change listener log'),
        const SizedBox(height: 12),
        for (final line in store.changeLog)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(line, style: mono),
          ),
        Text(
          'Change a flag in LaunchDarkly, or switch shoppers, and the changes show up here.',
          style: mono.copyWith(color: mutedText),
        ),
        const SizedBox(height: 32),

        const SubHeading('Custom event log'),
        const SizedBox(height: 12),
        for (final line in store.eventLog)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(line, style: mono),
          ),
        Text(
          'Add something to your cart, and the event sent to LaunchDarkly shows up here.',
          style: mono.copyWith(color: mutedText),
        ),
      ],
    );
  }
}

class FlagRow extends StatelessWidget {
  const FlagRow(this.flagKey, this.value, this.reason, {super.key, this.bold = false});

  final String flagKey;
  final String value;
  final String reason;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = mono.copyWith(fontSize: 10, fontWeight: bold ? FontWeight.bold : FontWeight.normal);

    // Screen readers read the row as one item.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            // Each column is as wide as its usual text needs. A longer text
            // goes on to a second line.
            Expanded(flex: 17, child: Text(flagKey, style: style)),
            Expanded(flex: 14, child: Text(value, style: style)),
            Expanded(flex: 19, child: Text(reason, style: style)),
          ],
        ),
      ),
    );
  }
}

// --- Small building blocks --------------------------------------------------

class Panel extends StatelessWidget {
  const Panel({super.key, required this.background, required this.children});

  final Color background;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(30)),
      // The text colour for everything inside the panel.
      child: DefaultTextStyle.merge(
        style: TextStyle(color: background == darkPanel ? Colors.white : ink),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text.toUpperCase(), style: mono.copyWith(letterSpacing: 1)),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Semantics(
        header: true,
        child: Text(text, style: const TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class SubHeading extends StatelessWidget {
  const SubHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.bold, color: lime),
      ),
    );
  }
}
