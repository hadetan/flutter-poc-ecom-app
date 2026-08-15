import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'common/widgets/loading_view.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/products/screens/products_screen.dart';
import 'models/user.dart';

// Lets AuthGate pop back to the root route from outside the widget tree
// that's currently on screen — needed because logging out from a pushed
// screen (product details, cart) only rebuilds the route AuthGate sits
// on, which is hidden underneath until something pops back to it.
final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'DummyJSON Store',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)),
      home: const AuthGate(),
    );
  }
}

/// Watches auth state once at the app root and swaps between the login
/// screen and the storefront — individual screens don't need their own
/// route guards because they're only ever reachable from inside here.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Signing out can be triggered from any pushed screen (AppScaffold's
    // logout button is on every one of them). Swapping AuthGate's own
    // build result to LoginScreen only changes the bottom of the
    // Navigator stack — anything pushed on top keeps covering it — so we
    // explicitly unwind the stack back to that bottom route here.
    ref.listen<AsyncValue<User?>>(authProvider, (previous, next) {
      final wasSignedIn = previous?.value != null;
      final isNowSignedOut = next.value == null;
      if (wasSignedIn && isNowSignedOut) {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () => const Scaffold(body: LoadingView()),
      // A failed session restore is treated the same as "signed out" —
      // LoginScreen reads authProvider itself and shows the failed-login
      // message inline, so this doesn't need its own error branch.
      error: (_, _) => const LoginScreen(),
      data: (user) => user == null ? const LoginScreen() : const ProductsScreen(),
    );
  }
}
