import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth.dart';
import '../../features/match/match.dart';
import '../../features/user_profile/presentation/pages/profile_setup_page.dart';
import '../../features/user_profile/presentation/pages/profile_edit_page.dart';
import '../../features/user_profile/presentation/pages/player_profile_page.dart';
import '../../features/team/presentation/pages/create_team_page.dart';
import '../../features/team/presentation/pages/edit_team_page.dart';
import '../../features/team/presentation/pages/my_teams_page.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

CustomTransitionPage<void> _slidePage(LocalKey key, Widget child) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final slide = Tween<Offset>(
        begin: const Offset(1.0, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final slideBack = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.15, 0),
      ).animate(
          CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeIn));
      return SlideTransition(
        position: slide,
        child: SlideTransition(
          position: slideBack,
          child: child,
        ),
      );
    },
  );
}

CustomTransitionPage<void> _fadePage(LocalKey key, Widget child) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
      opacity:
          CurvedAnimation(parent: animation, curve: Curves.easeInOut),
      child: child,
    ),
  );
}

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (c, s) => _fadePage(s.pageKey, const AuthGatePage()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (c, s) => _fadePage(s.pageKey, const LoginPage()),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (c, s) => _slidePage(s.pageKey, const RegisterPage()),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (c, s) =>
            _slidePage(s.pageKey, const ForgotPasswordPage()),
      ),
      GoRoute(
        path: '/profile-setup',
        pageBuilder: (c, s) => _fadePage(s.pageKey, const ProfileSetupPage()),
      ),
      GoRoute(
        path: '/profile-edit',
        pageBuilder: (c, s) => _slidePage(s.pageKey, const ProfileEditPage()),
      ),
      GoRoute(
        path: '/create-team',
        pageBuilder: (c, s) => _slidePage(s.pageKey, const CreateTeamPage()),
      ),
      GoRoute(
        path: '/my-teams',
        pageBuilder: (c, s) => _slidePage(s.pageKey, const MyTeamsPage()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (c, s) => _fadePage(s.pageKey, const HomePage()),
      ),
      GoRoute(
        path: '/create-match',
        pageBuilder: (c, s) =>
            _slidePage(s.pageKey, const CreateMatchPage()),
      ),
      GoRoute(
        path: '/match/:matchId/toss',
        pageBuilder: (c, s) {
          final id = s.pathParameters['matchId']!;
          return _slidePage(s.pageKey, TossPage(matchId: id));
        },
      ),
      GoRoute(
        path: '/match/:matchId/live',
        pageBuilder: (c, s) {
          final id = s.pathParameters['matchId']!;
          return _slidePage(s.pageKey, LiveScoringPage(matchId: id));
        },
      ),
      GoRoute(
        path: '/match/:matchId/view',
        pageBuilder: (c, s) {
          final id = s.pathParameters['matchId']!;
          return _slidePage(s.pageKey, LiveViewPage(matchId: id));
        },
      ),
      GoRoute(
        path: '/match/:matchId/detail',
        pageBuilder: (c, s) {
          final id = s.pathParameters['matchId']!;
          return _slidePage(s.pageKey, MatchDetailPage(matchId: id));
        },
      ),
      GoRoute(
        path: '/history',
        pageBuilder: (c, s) =>
            _slidePage(s.pageKey, const MatchHistoryPage()),
      ),
      GoRoute(
        path: '/player/:uid',
        pageBuilder: (c, s) {
          final uid = s.pathParameters['uid']!;
          return _slidePage(s.pageKey, PlayerProfilePage(uid: uid));
        },
      ),
      GoRoute(
        path: '/team/:teamId/edit',
        pageBuilder: (c, s) {
          final teamId = s.pathParameters['teamId']!;
          return _slidePage(s.pageKey, EditTeamPage(teamId: teamId));
        },
      ),
    ],
  );
}
