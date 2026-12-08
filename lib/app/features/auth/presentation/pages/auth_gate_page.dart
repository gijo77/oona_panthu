import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../infra/providers/auth_providers.dart';
import '../../../user_profile/infra/providers/user_profile_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';

class AuthGatePage extends ConsumerWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);
    return authAsync.when(
      data: (user) {
        if (user == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/login');
          });
          return const _SplashScreen();
        }

        // User is signed in — check if profile exists
        final profileAsync = ref.watch(profileExistsProvider(user.uid));
        return profileAsync.when(
          data: (exists) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                context.go(exists ? '/home' : '/profile-setup');
              }
            });
            return const _SplashScreen();
          },
          loading: () => const _SplashScreen(),
          error: (_, __) {
            // On error fall through to home — profile check is best-effort
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go('/home');
            });
            return const _SplashScreen();
          },
        );
      },
      loading: () => const _SplashScreen(),
      error: (_, __) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.go('/login');
        });
        return const _SplashScreen();
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BroadcastHeader(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 42),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sports_cricket, size: 64, color: Colors.white),
              SizedBox(height: 16),
              Text(
                'ஓணப்பந்து',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 40),
              CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
