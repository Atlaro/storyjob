// lib/features/auth/screens/storyjob_session_gate.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/main.dart' show kStoryJobWebWorkspace;

class StoryJobSessionGate extends StatelessWidget {
  final Widget unauthenticatedScreen;
  final Widget mobileAuthenticatedBuilder;
  final Widget? webAuthenticatedBuilder;
  final Widget? webUnauthenticatedScreen;

  const StoryJobSessionGate({
    super.key,
    required this.unauthenticatedScreen,
    required this.mobileAuthenticatedBuilder,
    this.webAuthenticatedBuilder,
    this.webUnauthenticatedScreen,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = palette.isLightAiry
            ? const Color(0xFF0E7490)
            : StoryJobTheme.accentSecondaryFor(context);

        return StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: palette.workspaceBackground,
                body: Center(
                  child: CircularProgressIndicator(
                    color: accent,
                    strokeWidth: 2.2,
                  ),
                ),
              );
            }

            final user = snapshot.data ?? FirebaseAuth.instance.currentUser;
            final isWebWorkspace = kIsWeb && kStoryJobWebWorkspace;

            if (user == null) {
              if (isWebWorkspace && webUnauthenticatedScreen != null) {
                return webUnauthenticatedScreen!;
              }
              return unauthenticatedScreen;
            }

            if (isWebWorkspace && webAuthenticatedBuilder != null) {
              return webAuthenticatedBuilder!;
            }
            return mobileAuthenticatedBuilder;
          },
        );
      },
    );
  }
}
