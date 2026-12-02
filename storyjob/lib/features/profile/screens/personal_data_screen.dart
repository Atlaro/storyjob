// lib/features/profile/screens/personal_data_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';

class PersonalDataScreen extends StatefulWidget {
  const PersonalDataScreen({super.key});

  @override
  State<PersonalDataScreen> createState() => _PersonalDataScreenState();
}

class _PersonalDataScreenState extends State<PersonalDataScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _handleController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _locationController;
  late TextEditingController _taglineController;

  bool _isLoading = true;
  bool _isSaving = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;
  String get _uid => _currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController()..addListener(_onFormChanged);
    _handleController = TextEditingController()..addListener(_onFormChanged);
    _emailController = TextEditingController()..addListener(_onFormChanged);
    _phoneController = TextEditingController();
    _locationController = TextEditingController()..addListener(_onFormChanged);
    _taglineController = TextEditingController()..addListener(_onFormChanged);

    _loadUserData();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFormChanged);
    _handleController.removeListener(_onFormChanged);
    _emailController.removeListener(_onFormChanged);
    _locationController.removeListener(_onFormChanged);
    _taglineController.removeListener(_onFormChanged);
    _nameController.dispose();
    _handleController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (_uid.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(_uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _nameController.text = (data['displayName'] ??
                data['fullName'] ??
                data['name'] ??
                _currentUser?.displayName ??
                '')
            .toString();
        _handleController.text =
            (data['handle']?.toString().replaceAll('@', '') ?? '').trim();
        _emailController.text =
            (data['email'] ?? _currentUser?.email ?? '').toString();
        _phoneController.text = (data['phone'] ?? '').toString();
        _locationController.text = (data['location'] ?? '').toString();
        _taglineController.text =
            (data['bio'] ?? data['tagline'] ?? '').toString();
      } else {
        _nameController.text = _currentUser?.displayName ?? '';
        _emailController.text = _currentUser?.email ?? '';
      }
    } catch (e) {
      debugPrint('Fehler beim Laden der Profildaten: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _ensureAccountForSave() {
    final user = _currentUser;
    if (_uid.isEmpty || user == null || user.isAnonymous) {
      HapticFeedback.lightImpact();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const GuestUpgradeScreen(),
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _saveUserData() async {
    if (!_ensureAccountForSave()) return;
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    final palette = StoryJobPalette.resolve(context);

    try {
      final updatedName = _nameController.text.trim();
      final updatedHandle =
          _handleController.text.trim().toLowerCase().replaceAll('@', '');
      final updatedTagline = _taglineController.text.trim();
      final updatedLocation = _locationController.text.trim();

      final batch = FirebaseFirestore.instance.batch();

      final userRef = FirebaseFirestore.instance.collection('users').doc(_uid);
      batch.set(
        userRef,
        {
          'displayName': updatedName,
          'fullName': updatedName,
          'name': updatedName,
          'handle': '@$updatedHandle',
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'location': updatedLocation,
          'bio': updatedTagline,
          'tagline': updatedTagline,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      final identityRef =
          FirebaseFirestore.instance.collection('user_identities').doc(_uid);
      batch.set(
        identityRef,
        {
          'displayName': updatedName,
          'tagline': updatedTagline,
          'location': updatedLocation,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      if (_currentUser != null && _currentUser!.displayName != updatedName) {
        await _currentUser!.updateDisplayName(updatedName);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profilangaben gespeichert.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.textPrimary,
              ),
            ),
            backgroundColor: palette.cardSurfaceElevated,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: palette.cardBorder),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Fehler beim Speichern: $e'),
            backgroundColor: Colors.red.shade900,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  int _completedCoreFieldsCount() {
    final checks = [
      _nameController.text.trim().isNotEmpty,
      _handleController.text.trim().isNotEmpty,
      _taglineController.text.trim().isNotEmpty,
      _emailController.text.trim().contains('@'),
      _locationController.text.trim().isNotEmpty,
    ];
    return checks.where((ok) => ok).length;
  }

  Widget _buildCompletenessBar(StoryJobPalette palette, Color accent) {
    final filled = _completedCoreFieldsCount();
    const total = 5;
    final ratio = (filled / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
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
                'PROFIL-ANGABEN',
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$filled / $total',
                style: TextStyle(
                  color: accent,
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
              valueColor: AlwaysStoppedAnimation<Color>(accent),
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
        const accentColor = StoryJobTheme.champagneGold;
        final primaryFill = palette.accentPrimary;
        final isBrightPrimary = primaryFill.computeLuminance() > 0.45;
        final buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.textPrimary,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Persönliche Angaben',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              TextButton(
                onPressed: _isSaving ? null : _saveUserData,
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: accentColor,
                        ),
                      )
                    : const Text(
                        'Speichern',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: accentColor),
                )
              : SafeArea(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding:
                          const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 40.0),
                      children: [
                        Text(
                          'Basisdaten für dein Profil und passende Impulse mit Teams.',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildCompletenessBar(palette, accentColor),
                        const SizedBox(height: 20),
                        _buildSectionLabel('PROFIL & AUSRICHTUNG', palette),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: palette.cardSurfaceElevated,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: palette.borderSubtle,
                              width: 0.8,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildFormField(
                                palette: palette,
                                controller: _nameController,
                                label: 'Name',
                                icon: Icons.person_outline_rounded,
                                hint: 'Vor- und Nachname',
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Name erforderlich'
                                        : null,
                              ),
                              _buildDivider(palette),
                              _buildFormField(
                                palette: palette,
                                controller: _handleController,
                                label: 'Handle',
                                icon: Icons.alternate_email_rounded,
                                hint: 'dein_handle',
                                prefixText: '@',
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Handle erforderlich'
                                        : null,
                              ),
                              _buildDivider(palette),
                              _buildFormField(
                                palette: palette,
                                controller: _taglineController,
                                label: 'Fokus & Haltung',
                                icon: Icons.short_text_rounded,
                                hint: 'Arbeitsweise & Ziele in 1–2 Sätzen',
                                maxLines: 3,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildSectionLabel('KONTAKT & REGION', palette),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: palette.cardSurfaceElevated,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: palette.borderSubtle,
                              width: 0.8,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildFormField(
                                palette: palette,
                                controller: _emailController,
                                label: 'E-Mail',
                                icon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) =>
                                    (v == null || !v.contains('@'))
                                        ? 'Gültige E-Mail erforderlich'
                                        : null,
                              ),
                              _buildDivider(palette),
                              _buildFormField(
                                palette: palette,
                                controller: _phoneController,
                                label: 'Telefon (opt.)',
                                icon: Icons.phone_outlined,
                                keyboardType: TextInputType.phone,
                                hint: '+49 ...',
                              ),
                              _buildDivider(palette),
                              _buildFormField(
                                palette: palette,
                                controller: _locationController,
                                label: 'Region',
                                icon: Icons.location_on_outlined,
                                hint: 'Ort / Region oder Remote',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveUserData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryFill,
                              foregroundColor: buttonFg,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Text(
                              _isSaving
                                  ? 'Wird gespeichert...'
                                  : 'Angaben übernehmen',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

  Widget _buildFormField({
    required StoryJobPalette palette,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    String? prefixText,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment:
            maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: maxLines > 1 ? 8.0 : 0.0),
            child: Icon(icon, color: palette.textSecondary, size: 19),
          ),
          const SizedBox(width: 14),
          Padding(
            padding: EdgeInsets.only(top: maxLines > 1 ? 8.0 : 0.0),
            child: SizedBox(
              width: 100,
              child: Text(
                label,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              validator: validator,
              maxLines: maxLines,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                prefixText: prefixText,
                prefixStyle: TextStyle(
                  color: StoryJobTheme.champagneGold.withValues(alpha: 0.9),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                hintStyle: TextStyle(color: palette.textMuted, fontSize: 13),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
        ],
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
