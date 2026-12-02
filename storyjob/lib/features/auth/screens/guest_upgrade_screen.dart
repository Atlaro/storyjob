// lib/features/auth/screens/guest_upgrade_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_button.dart';
import 'package:storyjob/core/widgets/mystic_scaffold.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';
import 'package:storyjob/features/talent/screens/talent_navigation_screen.dart';

class GuestUpgradeScreen extends StatelessWidget {
  const GuestUpgradeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = palette.cyanAccent;

        return MysticScaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: palette.textPrimary),
          ),
          body: Center(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.14),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.45),
                            width: 0.8,
                          ),
                        ),
                        child: Icon(
                          Icons.verified_user_outlined,
                          size: 48,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Stände dauerhaft sichern',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Mit einem Konto bleiben deine DNA-Angaben, Aufnahmen und Dialoge geräteübergreifend erhalten.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: palette.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 36),
                    GlassButton(
                      label: 'Konto erstellen',
                      isPrimaryGlow: true,
                      height: 54,
                      borderRadius: 16,
                      icon: Icons.person_add_rounded,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const DnaAuthScreen(selectedRole: 'talent'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 50,
                      child: TextButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => const TalentNavigationScreen(),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Als Gast weiter ansehen',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
