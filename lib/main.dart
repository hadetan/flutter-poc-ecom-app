import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'common/widgets/loading_view.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
    final authState = ref.watch(authProvider);

    return authState.when(
      loading: () => const Scaffold(body: LoadingView()),
      // A failed session restore is treated the same as "signed out" —
      // LoginScreen reads authProvider itself and shows the failed-login
      // message inline, so this doesn't need its own error branch.
      error: (_, _) => const LoginScreen(),
      data: (user) => user == null ? const LoginScreen() : const _SignedInPlaceholder(),
    );
  }
}

// Replaced with the real ProductsScreen in Task 16, once it exists.
class _SignedInPlaceholder extends StatelessWidget {
  const _SignedInPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Signed in — products screen coming soon.')));
  }
}
