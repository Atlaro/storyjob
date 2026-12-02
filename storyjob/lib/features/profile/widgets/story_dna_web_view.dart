// lib/features/profile/widgets/story_dna_web_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';

class StoryDnaWebView extends StatelessWidget {
  final String profileId;

  const StoryDnaWebView({
    super.key,
    required this.profileId,
  });

  void _shareProfile(BuildContext context) {
    HapticFeedback.lightImpact();
    final cleanHandle = profileId.replaceAll('@', '');
    final url = 'https://storyjob.de/@$cleanHandle';

    Clipboard.setData(ClipboardData(text: url));

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Profil-Link $url in Zwischenablage kopiert ✨',
          style: TextStyle(
            color: StoryJobTheme.textPrimaryFor(context),
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
        backgroundColor: StoryJobTheme.surfaceFor(context, elevated: true),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: StoryJobTheme.borderFor(context)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleanHandle = profileId.replaceAll('@', '');
    final profileUrl = 'https://storyjob.de/@$cleanHandle';

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundFor(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          '@$cleanHandle • StoryJob DNA®',
          style: TextStyle(
            color: StoryJobTheme.textPrimaryFor(context),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: StoryJobTheme.textPrimaryFor(context), size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share_rounded,
                color: StoryJobTheme.accentSecondaryFor(context)),
            tooltip: 'Profil teilen',
            onPressed: () => _shareProfile(context),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          child: Container(
            constraints: BoxConstraints(maxWidth: 420),
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: StoryJobTheme.surfaceFor(context, elevated: true),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: StoryJobTheme.accentSecondaryFor(context)
                    .withValues(alpha: 0.35),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: StoryJobTheme.brandGradient,
                    boxShadow: [
                      BoxShadow(
                        color: StoryJobTheme.accentPrimaryFor(context)
                            .withValues(alpha: 0.35),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.fingerprint_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                SizedBox(height: 18),
                Text(
                  'Öffentliche StoryJob DNA® von @$cleanHandle',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: StoryJobTheme.textPrimaryFor(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  profileUrl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: StoryJobTheme.accentSecondaryFor(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 18),
                Text(
                  'Dieses Profil ist öffentlich abrufbar. Teams, Initiativen und Gleichgesinnte können deine Audio-Story und Wertebasis direkt im Browser erleben – ohne Lebenslauf und ohne Barrieren.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: StoryJobTheme.textSecondaryFor(context),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StoryJobTheme.accentPrimaryFor(context),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () => _shareProfile(context),
                    icon: Icon(Icons.copy_rounded, size: 17),
                    label: Text(
                      'Profil-Link kopieren ✨',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
