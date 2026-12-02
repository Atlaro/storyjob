// lib/features/settings/screens/settings_screen.dart
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';
import 'package:storyjob/features/auth/screens/role_selection_screen.dart';
import 'package:storyjob/features/profile/screens/personal_data_screen.dart';
import 'package:storyjob/features/settings/screens/widgets/feedback_dialog.dart';
import 'package:storyjob/features/settings/screens/widgets/legal_licenses_modal.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _matchAlerts = true;
  bool _voiceAutoPlay = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsPreferences();
  }

  Future<void> _loadSettingsPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _pushNotifications = prefs.getBool('settings_push') ?? true;
      _matchAlerts = prefs.getBool('settings_alerts') ?? true;
      _voiceAutoPlay = prefs.getBool('settings_autoplay') ?? false;
    });
  }

  Future<void> _updatePref(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void _showLogoutDialog(StoryJobPalette palette) {
    HapticFeedback.heavyImpact();
    final isGuest = FirebaseAuth.instance.currentUser?.isAnonymous ?? true;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.cardBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFEF4444).withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Color(0xFFEF4444),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isGuest ? 'Gast-Sitzung beenden?' : 'Abmelden?',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isGuest
                        ? 'Nicht dauerhaft gesicherte Gast-Entwürfe können beim Beenden verloren gehen.'
                        : 'Möchtest du dich von deinem StoryJob®-Konto abmelden?',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.textSecondary,
                            side: BorderSide(color: palette.borderSubtle),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Abbrechen',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await FirebaseAuth.instance.signOut();
                            if (!mounted) return;
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute<void>(
                                builder: (_) => const RoleSelectionScreen(),
                              ),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Abmelden',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Stufe 1: Klarer Hinweis vor der Kontolöschung
  void _showDeleteAccountDialog(StoryJobPalette palette) {
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated.withValues(alpha: 0.98),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.delete_forever_rounded,
                          color: Color(0xFFEF4444),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Kontolöschung bestätigen',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Dein StoryJob®-Konto sowie zugehörige DNA-, Team-, Match- und Medieninhalte werden dauerhaft entfernt.',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.textSecondary,
                            side: BorderSide(color: palette.borderSubtle),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Abbrechen',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _showFinalDeleteConfirmationDialog(palette);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Weiter',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Stufe 2: Tipp-Bestätigung durch Eingabe von LÖSCHEN
  void _showFinalDeleteConfirmationDialog(StoryJobPalette palette) {
    final confirmController = TextEditingController();
    bool isDeleting = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isConfirmed =
              confirmController.text.trim().toUpperCase() == 'LÖSCHEN';

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 22),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: palette.cardSurfaceElevated.withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Endgültige Löschung',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Bitte LÖSCHEN eintippen und bestätigen.',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: confirmController,
                        autofocus: true,
                        enabled: !isDeleting,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (_) => setDialogState(() {}),
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                        decoration: InputDecoration(
                          hintText: 'LÖSCHEN',
                          hintStyle: TextStyle(
                            color: palette.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                          filled: true,
                          fillColor: palette.workspaceBackground
                              .withValues(alpha: 0.7),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: palette.borderSubtle),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFEF4444),
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isDeleting
                                  ? null
                                  : () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.textSecondary,
                                side: BorderSide(color: palette.borderSubtle),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                              child: const Text(
                                'Abbrechen',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: (!isConfirmed || isDeleting)
                                  ? null
                                  : () async {
                                      setDialogState(() => isDeleting = true);
                                      await _performAccountDeletion(
                                          ctx, palette);
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEF4444),
                                disabledBackgroundColor: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.25),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                              child: isDeleting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Endgültig löschen',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(confirmController.dispose);
  }

  Future<void> _performAccountDeletion(
    BuildContext dialogContext,
    StoryJobPalette palette,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
      return;
    }

    try {
      await _deleteStorageFolder('users/${user.uid}');
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .delete();
      await user.delete();

      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const RoleSelectionScreen(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
      if (!mounted) return;

      final message = e.code == 'requires-recent-login'
          ? 'Bitte kurz neu anmelden und die Löschung erneut bestätigen.'
          : 'Kontolöschung fehlgeschlagen: ${e.message ?? e.code}';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kontolöschung fehlgeschlagen: $e'),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteStorageFolder(String path) async {
    try {
      final listResult = await FirebaseStorage.instance.ref(path).listAll();
      for (final item in listResult.items) {
        await item.delete();
      }
      for (final prefix in listResult.prefixes) {
        await _deleteStorageFolder(prefix.fullPath);
      }
    } catch (_) {}
  }

  void _showHelpAndContactDialog(
      BuildContext context, StoryJobPalette palette) {
    HapticFeedback.lightImpact();
    final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
    final copyFg = isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: palette.cyanAccent.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: palette.cyanAccent.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.help_outline_rounded,
                          color: palette.cyanAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Hilfe & Kontakt',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Direkter Kontakt für Fragen und Rückmeldungen:',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.borderSubtle),
                    ),
                    child: Text(
                      'story.job@outlook.de',
                      style: TextStyle(
                        color: palette.cyanAccent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.textSecondary,
                            side: BorderSide(color: palette.borderSubtle),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Schließen',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await Clipboard.setData(
                              const ClipboardData(text: 'story.job@outlook.de'),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'E-Mail-Adresse kopiert.',
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  backgroundColor: palette.cardSurfaceElevated,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(
                                      color: palette.borderSubtle,
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primaryViolet,
                            foregroundColor: copyFg,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text(
                            'Kopieren',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivePrefsBar(StoryJobPalette palette) {
    final activeCount = (_pushNotifications ? 1 : 0) +
        (_matchAlerts ? 1 : 0) +
        (_voiceAutoPlay ? 1 : 0);
    final ratio = (activeCount / 3).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SIGNAL-OPTIONEN AKTIV',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$activeCount / 3',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: palette.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final currentMode = StoryJobThemeController.instance.mode;
        final accent = palette.cyanAccent;

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          appBar: AppBar(
            leading: Semantics(
              label: 'Zurück',
              button: true,
              child: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: palette.textPrimary,
                  size: 18,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            title: Text(
              'Einstellungen',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: SafeArea(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 40.0),
              children: [
                _buildSectionLabel('DARSTELLUNG', palette),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dunkel als Standard – Hell und System sind gleichwertig wählbar.',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildModeChip(
                            palette: palette,
                            label: 'Dunkel',
                            selected:
                                currentMode == StoryJobVisualMode.darkFocused,
                            accent: accent,
                            onTap: () => StoryJobThemeController.instance
                                .setMode(StoryJobVisualMode.darkFocused),
                          ),
                          const SizedBox(width: 8),
                          _buildModeChip(
                            palette: palette,
                            label: 'Hell',
                            selected: currentMode ==
                                StoryJobVisualMode.lightAiryWithDarkAccents,
                            accent: accent,
                            onTap: () => StoryJobThemeController.instance
                                .setMode(StoryJobVisualMode
                                    .lightAiryWithDarkAccents),
                          ),
                          const SizedBox(width: 8),
                          _buildModeChip(
                            palette: palette,
                            label: 'System',
                            selected:
                                currentMode == StoryJobVisualMode.systemAuto,
                            accent: accent,
                            onTap: () => StoryJobThemeController.instance
                                .setMode(StoryJobVisualMode.systemAuto),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('KONTO & SICHERHEIT', palette),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildRowItem(
                        palette: palette,
                        icon: Icons.person_outline_rounded,
                        title: 'Persönlicher Bereich',
                        value: 'Name, Region, Bio',
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PersonalDataScreen(),
                            ),
                          );
                        },
                      ),
                      _buildDivider(palette),
                      _buildRowItem(
                        palette: palette,
                        icon: Icons.shield_outlined,
                        title: 'Login & Sicherheit',
                        value: 'Zugang, Schutz',
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const DnaAuthScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('MITTEILUNGEN & AUDIO', palette),
                const SizedBox(height: 8),
                _buildActivePrefsBar(palette),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildSwitchRow(
                        palette: palette,
                        title: 'Push-Mitteilungen',
                        subtitle: 'Updates zu Resonanz & Dialogen',
                        value: _pushNotifications,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(() => _pushNotifications = val);
                          _updatePref('settings_push', val);
                        },
                      ),
                      _buildDivider(palette),
                      _buildSwitchRow(
                        palette: palette,
                        title: 'Resonanz-Hinweise',
                        subtitle: 'Mitteilung bei hoher Passung',
                        value: _matchAlerts,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(() => _matchAlerts = val);
                          _updatePref('settings_alerts', val);
                        },
                      ),
                      _buildDivider(palette),
                      _buildSwitchRow(
                        palette: palette,
                        title: 'Voice-Story Autoplay',
                        subtitle: 'Sprachbeiträge beim Scrollen anspielen',
                        value: _voiceAutoPlay,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setState(() => _voiceAutoPlay = val);
                          _updatePref('settings_autoplay', val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('SUPPORT & FEEDBACK', palette),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildRowItem(
                        palette: palette,
                        icon: Icons.rate_review_outlined,
                        title: 'Feedback & Ideen',
                        value: 'Rückmeldung',
                        onTap: () => FeedbackDialog.show(context),
                      ),
                      _buildDivider(palette),
                      _buildRowItem(
                        palette: palette,
                        icon: Icons.help_outline_rounded,
                        title: 'Hilfe & Support',
                        value: 'Kontakt',
                        onTap: () =>
                            _showHelpAndContactDialog(context, palette),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('RECHTLICHES', palette),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: _buildRowItem(
                    palette: palette,
                    icon: Icons.description_outlined,
                    title: 'Impressum & Lizenzen',
                    value: 'Open Source',
                    onTap: () => LegalLicensesModal.show(context),
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('KONTO-VERWALTUNG', palette),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        onTap: () => _showLogoutDialog(palette),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 2),
                        leading: Icon(
                          Icons.logout_rounded,
                          color: palette.textSecondary,
                          size: 20,
                        ),
                        title: Text(
                          'Abmelden',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: palette.textMuted,
                          size: 12,
                        ),
                      ),
                      _buildDivider(palette),
                      ListTile(
                        onTap: () => _showDeleteAccountDialog(palette),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 2),
                        leading: const Icon(
                          Icons.delete_forever_rounded,
                          color: Color(0xFFEF4444),
                          size: 20,
                        ),
                        title: const Text(
                          'Konto löschen',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Konto und zugehörige Daten dauerhaft entfernen',
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: palette.textMuted,
                          size: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'StoryJob® · Version 1.0.0',
                    style: TextStyle(color: palette.textMuted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionLabel(String title, StoryJobPalette palette) {
    return Text(
      title,
      style: TextStyle(
        color: palette.textMuted,
        fontWeight: FontWeight.w700,
        fontSize: 11,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildRowItem({
    required StoryJobPalette palette,
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: palette.cyanAccent, size: 19),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (value.isNotEmpty) ...[
              Text(
                value,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: palette.textMuted,
              size: 12,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow({
    required StoryJobPalette palette,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: palette.cyanAccent,
            activeTrackColor: palette.cyanAccent.withValues(alpha: 0.25),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildModeChip({
    required StoryJobPalette palette,
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color:
                selected ? accent.withValues(alpha: 0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : palette.borderSubtle,
              width: selected ? 1.4 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? palette.textPrimary : palette.textSecondary,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(StoryJobPalette palette) {
    return Divider(
      height: 1,
      thickness: 0.8,
      indent: 16,
      endIndent: 16,
      color: palette.borderSubtle,
    );
  }
}
