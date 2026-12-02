// lib/features/auth/screens/dna_auth_screen.dart
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/Teams/screens/team_navigation_screen.dart';
import 'package:storyjob/features/talent/screens/talent_navigation_screen.dart';

class DnaAuthScreen extends StatefulWidget {
  final String selectedRole;

  const DnaAuthScreen({super.key, this.selectedRole = 'talent'});

  @override
  State<DnaAuthScreen> createState() => _DnaAuthScreenState();
}

class _DnaAuthScreenState extends State<DnaAuthScreen> {
  bool _isLogin = false;
  bool _showEmailForm = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool get _isTeam => widget.selectedRole == 'team';

  Color _roleAccent(StoryJobPalette palette) {
    if (_isTeam) {
      return palette.isLightAiry
          ? const Color(0xFF2563EB)
          : StoryJobTheme.accentPrimaryFor(context);
    }
    return palette.isLightAiry
        ? const Color(0xFF0E7490)
        : StoryJobTheme.accentSecondaryFor(context);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchAuthMode(bool toLogin) {
    HapticFeedback.selectionClick();
    setState(() {
      _isLogin = toLogin;
      _formKey.currentState?.reset();
    });
  }

  void _showLegalNotice(
    StoryJobPalette palette,
    String title,
    String bodyText,
  ) {
    final accent = _roleAccent(palette);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surfaceStandard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.borderSubtle),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: palette.primaryText,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        content: Text(
          bodyText,
          style: TextStyle(
            color: palette.secondaryText,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Schließen',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _ensureUserBackbone(User user, {String? customName}) async {
    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await userRef.get();

    if (!snapshot.exists) {
      await userRef.set({
        'uid': user.uid,
        'displayName': customName ??
            user.displayName ??
            (user.isAnonymous
                ? 'Gast-Entdecker'
                : (_isTeam
                    ? 'Neues StoryJob\u2122 Team'
                    : 'StoryJob\u2122 Mitglied')),
        'email': user.email ?? '',
        'role': widget.selectedRole,
        'isGuest': user.isAnonymous,
        'dnaVerified': false,
        'signatureCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return widget.selectedRole;
    }

    final existingRole = snapshot.data()?['role'] as String?;
    final effectiveRole =
        (_isLogin && existingRole != null && existingRole.isNotEmpty)
            ? existingRole
            : widget.selectedRole;

    await userRef.set({
      'uid': user.uid,
      'role': effectiveRole,
      'isGuest': user.isAnonymous,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return effectiveRole;
  }

  Future<void> _navigateByRole(User user) async {
    final targetRole = await _ensureUserBackbone(user);
    if (!mounted) return;

    final openTeam = targetRole == 'team';
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            openTeam ? const TeamNavigationScreen() : const TalentNavigationScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> _continueAsGuest() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();

    try {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      if (credential.user != null) {
        await _navigateByRole(credential.user!);
      }
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(_mapFirebaseError(e.code, e.message));
    } catch (_) {
      _showErrorSnackBar('Gastzugang ist aktuell nicht verfügbar.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitAuth() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      UserCredential credential;
      final password = _passwordController.text;

      if (_isLogin) {
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: password,
        );
      } else {
        credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: password,
        );

        final user = credential.user;
        if (user != null) {
          final cleanName = _nameController.text.trim();
          await user.updateDisplayName(cleanName);
          await _ensureUserBackbone(user, customName: cleanName);
        }
      }

      if (credential.user != null) {
        await _navigateByRole(credential.user!);
      }
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(_mapFirebaseError(e.code, e.message));
    } catch (_) {
      _showErrorSnackBar('Ein unerwarteter Fehler ist aufgetreten.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showErrorSnackBar('Bitte gib zuerst oben deine E-Mail-Adresse ein.');
      return;
    }

    HapticFeedback.lightImpact();
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Link zum Zurücksetzen wurde an $email gesendet.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(_mapFirebaseError(e.code, e.message));
    }
  }

  String _createNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  String _sha256OfString(String input) {
    final bytes = utf8.encode(input);
    return sha256.convert(bytes).toString();
  }

  Future<void> _signInWithApple() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final rawNonce = _createNonce();
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: _sha256OfString(rawNonce),
      );

      final idToken = appleCredential.identityToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'apple-missing-id-token',
          message: 'Apple hat kein gültiges Anmelde-Token zurückgegeben.',
        );
      }

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: idToken,
        rawNonce: rawNonce,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(oauthCredential);

      final user = userCredential.user;
      if (user == null) return;

      final givenName = appleCredential.givenName?.trim() ?? '';
      final familyName = appleCredential.familyName?.trim() ?? '';
      final appleName = '$givenName $familyName'.trim();

      if (appleName.isNotEmpty && (user.displayName?.trim().isEmpty ?? true)) {
        await user.updateDisplayName(appleName);
        await user.reload();
      }

      await _navigateByRole(FirebaseAuth.instance.currentUser ?? user);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code != AuthorizationErrorCode.canceled) {
        _showErrorSnackBar('Die Anmeldung mit Apple ist fehlgeschlagen.');
      }
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(_mapFirebaseError(e.code, e.message));
    } catch (_) {
      _showErrorSnackBar('Die Anmeldung mit Apple ist fehlgeschlagen.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();
    try {
      UserCredential credential;

      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider()..addScope('email');
        credential =
            await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) return;

        final googleAuth = await googleUser.authentication;
        if (googleAuth.idToken == null) {
          throw FirebaseAuthException(
            code: 'google-missing-id-token',
            message: 'Google hat kein gültiges ID-Token zurückgegeben.',
          );
        }

        final oauthCredential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        credential =
            await FirebaseAuth.instance.signInWithCredential(oauthCredential);
      }

      if (credential.user != null) {
        await _navigateByRole(credential.user!);
      }
    } on FirebaseAuthException catch (e) {
      _showErrorSnackBar(_mapFirebaseError(e.code, e.message));
    } catch (_) {
      _showErrorSnackBar('Die Anmeldung mit Google ist fehlgeschlagen.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _mapFirebaseError(String code, String? fallback) {
    switch (code) {
      case 'user-not-found':
      case 'invalid-credential':
        return 'E-Mail oder Passwort ist nicht korrekt.';
      case 'email-already-in-use':
        return 'Diese E-Mail-Adresse ist bereits registriert.';
      case 'weak-password':
        return 'Bitte wähle ein stärkeres Passwort (mind. 8 Zeichen).';
      case 'network-request-failed':
        return 'Keine Internetverbindung verfügbar.';
      default:
        return fallback ?? 'Authentifizierung fehlgeschlagen.';
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildHeaderLogo(BuildContext context, StoryJobPalette palette) {
    final isDark = !palette.isLightAiry;
    final primaryAsset = isDark
        ? 'assets/images/splash/branding.png'
        : 'assets/images/splash/branding_dark.png';
    final fallbackAsset = isDark
        ? 'assets/images/splash/branding_dark.png'
        : 'assets/images/splash/branding.png';

    return SizedBox(
      height: 30,
      child: Image.asset(
        primaryAsset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Text(
            'StoryJob\u2122',
            style: TextStyle(
              color: palette.primaryText,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = _roleAccent(palette);

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          appBar: AppBar(
            backgroundColor: palette.workspaceBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            toolbarHeight: 62,
            leading: IconButton(
              tooltip: _showEmailForm ? 'Zurück zur Auswahl' : 'Zurück',
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.primaryText,
                size: 19,
              ),
              onPressed: () {
                if (_showEmailForm) {
                  setState(() => _showEmailForm = false);
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            title: _buildHeaderLogo(context, palette),
            actions: [
              IconButton(
                tooltip: 'Darstellung wechseln',
                icon: Icon(
                  palette.isLightAiry
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  color: palette.secondaryText,
                  size: 20,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  StoryJobThemeController.instance.cycleMode();
                },
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: palette.borderSubtle),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: palette.surfaceStandard,
                      borderRadius: BorderRadius.circular(22),
                      border:
                          Border.all(color: palette.borderSubtle, width: 0.8),
                    ),
                    child: _showEmailForm
                        ? _buildEmailFormView(palette, accent)
                        : _buildGatewayView(palette, accent),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeToggleTabs(StoryJobPalette palette, Color accent) {
    Widget tab(String label, bool targetLogin) {
      final active = _isLogin == targetLogin;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: _isLoading ? null : () => _switchAuthMode(targetLogin),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? palette.surfaceStandard : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? palette.borderSubtle : Colors.transparent,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: active ? palette.primaryText : palette.secondaryText,
                fontSize: 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Row(
        children: [
          tab('Neu starten', false),
          tab('Anmelden', true),
        ],
      ),
    );
  }

  Widget _buildGatewayView(StoryJobPalette palette, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isTeam ? Icons.groups_rounded : Icons.fingerprint_rounded,
                  size: 15,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Text(
                  _isTeam ? 'STORYJOB\u2122 TEAMS' : 'STORYJOB\u2122 DNA',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          _isLogin
              ? (_isTeam
                  ? 'Willkommen zurück im Team-Bereich.'
                  : 'Willkommen zurück bei deiner Story.')
              : (_isTeam
                  ? 'Gemeinsames Wirken sichtbar machen.'
                  : 'Deine Werte und Stimme sichtbar machen.'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: palette.primaryText,
            letterSpacing: -0.4,
            height: 1.24,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _isLogin
              ? 'Melde dich an, um Begegnungen und Gespräche auf Augenhöhe fortzuführen.'
              : (_isTeam
                  ? 'Zeigt euren Arbeitsalltag und lernt passende Menschen kennen.'
                  : 'Kein Lebenslauf-Upload nötig – starte mit deiner Haltung in wenigen Schritten.'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: palette.secondaryText,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        _buildModeToggleTabs(palette, accent),
        const SizedBox(height: 22),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed:
                _isLoading ? null : () => setState(() => _showEmailForm = true),
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: palette.isLightAiry
                  ? Colors.white
                  : StoryJobTheme.backgroundFor(context),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.mail_outline_rounded, size: 18),
            label: Text(
              _isLogin ? 'Mit E-Mail anmelden' : 'Mit E-Mail registrieren',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 50,
          child: SignInWithAppleButton(
            text: 'Weiter mit Apple',
            onPressed: _isLoading ? () {} : _signInWithApple,
            style: palette.isLightAiry
                ? SignInWithAppleButtonStyle.black
                : SignInWithAppleButtonStyle.white,
            borderRadius: const BorderRadius.all(Radius.circular(12)),
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: _isLoading ? null : _signInWithGoogle,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color:
                  palette.isLightAiry ? palette.surfaceElevated : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: SvgPicture.asset(
                    'assets/icons/google-color.svg',
                    fit: BoxFit.contain,
                    placeholderBuilder: (_) => const Icon(
                      Icons.g_mobiledata_rounded,
                      color: Color(0xFF0F172A),
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Weiter mit Google',
                  style: TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!_isTeam) ...[
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                  child: Container(height: 1, color: palette.borderSubtle)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'oder unverbindlich testen',
                  style: TextStyle(
                    color: palette.mutedText,
                    fontSize: 12,
                  ),
                ),
              ),
              Expanded(
                  child: Container(height: 1, color: palette.borderSubtle)),
            ],
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _isLoading ? null : _continueAsGuest,
            style: TextButton.styleFrom(
              foregroundColor: accent,
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: const Text(
              'Als Gast fortfahren →',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            'Dein Einstieg bleibt erhalten, falls du später ein Konto anlegst.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.mutedText,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            Text(
              'Mit der Nutzung stimmst du unseren ',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.mutedText,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
            GestureDetector(
              onTap: () => _showLegalNotice(
                palette,
                'Nutzungsbedingungen',
                'StoryJob\u2122 unterstützt Menschen und Teams dabei, Werte, Arbeitsweise und Stimme sichtbar zu machen – unter storyjob.de/impressum/ einsehbar.',
              ),
              child: Text(
                'Nutzungsbedingungen',
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              ' und ',
              style: TextStyle(color: palette.mutedText, fontSize: 11.5),
            ),
            GestureDetector(
              onTap: () => _showLegalNotice(
                palette,
                'Datenschutz-Bestimmungen',
                'Deine Werte und Audio-Stimmen gehören jederzeit dir. Informationen findest du unter storyjob.de/datenschutz/.',
              ),
              child: Text(
                'Datenschutz-Bestimmungen',
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              ' zu.',
              style: TextStyle(color: palette.mutedText, fontSize: 11.5),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmailFormView(StoryJobPalette palette, Color accent) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isLogin ? 'Mit E-Mail anmelden' : 'Konto mit E-Mail anlegen',
            style: TextStyle(
              color: palette.primaryText,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isTeam
                ? 'Bereich: StoryJob\u2122 Teams'
                : 'Bereich: StoryJob\u2122 DNA',
            style: TextStyle(
              color: accent,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 22),
          _buildModeToggleTabs(palette, accent),
          const SizedBox(height: 22),
          if (!_isLogin) ...[
            _buildTextField(
              palette: palette,
              accent: accent,
              controller: _nameController,
              hintText:
                  _isTeam ? 'Name des Teams oder Unternehmens' : 'Dein Name',
              icon: _isTeam
                  ? Icons.groups_outlined
                  : Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              validator: (val) => val != null && val.trim().isEmpty
                  ? 'Bitte Namen eingeben'
                  : null,
            ),
            const SizedBox(height: 14),
          ],
          _buildTextField(
            palette: palette,
            accent: accent,
            controller: _emailController,
            hintText: 'E-Mail-Adresse',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (val) => val != null && !val.contains('@')
                ? 'Gültige E-Mail-Adresse eingeben'
                : null,
          ),
          const SizedBox(height: 14),
          _buildTextField(
            palette: palette,
            accent: accent,
            controller: _passwordController,
            hintText: 'Passwort',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
            obscureText: _obscurePassword,
            onToggleVisibility: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            validator: (val) =>
                val != null && val.length < 8 ? 'Mindestens 8 Zeichen' : null,
          ),
          if (!_isLogin) ...[
            const SizedBox(height: 14),
            _buildTextField(
              palette: palette,
              accent: accent,
              controller: _confirmPasswordController,
              hintText: 'Passwort wiederholen',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              obscureText: _obscureConfirmPassword,
              onToggleVisibility: () => setState(
                () => _obscureConfirmPassword = !_obscureConfirmPassword,
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Bitte Passwort wiederholen';
                }
                if (val != _passwordController.text) {
                  return 'Passwörter stimmen nicht überein';
                }
                return null;
              },
            ),
          ],
          if (_isLogin) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _resetPassword,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Passwort vergessen?',
                  style: TextStyle(
                    color: palette.secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _isLoading ? null : _submitAuth,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: palette.isLightAiry
                    ? Colors.white
                    : StoryJobTheme.backgroundFor(context),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: palette.isLightAiry
                            ? Colors.white
                            : StoryJobTheme.backgroundFor(context),
                        strokeWidth: 2.2,
                      ),
                    )
                  : Text(
                      _isLogin
                          ? (_isTeam
                              ? 'Als Team anmelden'
                              : 'StoryJob\u2122 öffnen')
                          : (_isTeam
                              ? 'StoryJob\u2122 Teams starten'
                              : 'StoryJob\u2122 DNA starten'),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required StoryJobPalette palette,
    required Color accent,
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? obscureText : false,
      keyboardType: keyboardType,
      style: TextStyle(color: palette.primaryText, fontSize: 14),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: palette.mutedText, fontSize: 13.5),
        prefixIcon: Icon(icon, color: palette.secondaryText, size: 19),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: palette.secondaryText,
                  size: 19,
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        filled: true,
        fillColor: palette.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 0.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDC2626)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDC2626)),
        ),
      ),
      validator: validator,
    );
  }
}