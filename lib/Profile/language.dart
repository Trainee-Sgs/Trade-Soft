import 'package:flutter/material.dart';

class AppColors {
  static const primary      = Color(0xFF0D2B4E);
  static const primaryMid   = Color(0xFF1A4A7A);
  static const primaryLight = Color(0xFF2B6CB0);
  static const bg           = Colors.white;
  static const textDark     = Color(0xFF1A2E45);
  static const textMid      = Color(0xFF6B7C93);
  static const textLight    = Color(0xFFAABBCC);
  static const border       = Color(0xFFE2E8F0);
  static const cyan         = Color(0xFF17A2B8);
  static const green        = Color(0xFF28A745);
  static const blue         = Color(0xFF007BFF);
  static const yellow       = Color(0xFFFFC107);
  static const red          = Color(0xFFDC3545);
}

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String _selected = 'en';

  static const _languages = [
    {'code': 'en', 'label': 'English',  'sub': 'English',   'symbol': 'A',  'color': 0xFF2B6CB0},
    {'code': 'ta', 'label': 'தமிழ்',   'sub': 'Tamil',     'symbol': 'த',  'color': 0xFF1A4A7A},
    {'code': 'ml', 'label': 'മലയാളം', 'sub': 'Malayalam', 'symbol': 'അ',  'color': 0xFF17A2B8},
    {'code': 'te', 'label': 'తెలుగు', 'sub': 'Telugu',    'symbol': 'త',  'color': 0xFF1A4A7A},
    {'code': 'kn', 'label': 'ಕನ್ನಡ',  'sub': 'Kannada',   'symbol': 'ಕ',  'color': 0xFF2B6CB0},
    {'code': 'hi', 'label': 'हिन्दी',  'sub': 'Hindi',     'symbol': 'आ', 'color': 0xFF0D2B4E},
  ];

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    return Scaffold(
      body: Container(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [

              SizedBox(height: sh * 0.020),

              // ── Image ────────────────────────────────────────────
              SizedBox(
                width:  sw * 0.400,
                height: sw * 0.320,
                child: Image.asset(
                  'assets/images/language_tradesoft.jpg',
                  fit: BoxFit.contain,
                ),
              ),

              SizedBox(height: sh * 0.015),

              // ── Title ────────────────────────────────────────────
              Text(
                'Select Language',
                style: TextStyle(
                  fontSize:   sw * 0.056,
                  fontWeight: FontWeight.w700,
                  color:      AppColors.textDark,
                ),
              ),
              SizedBox(height: sh * 0.008),

              // ── Subtitle ─────────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sw * 0.060),
                child: Text(
                  'Trade Soft supports multiple languages to enhance '
                      'your experience. Please select your preferred '
                      'language to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: sw * 0.030,
                    color:    AppColors.textMid,
                    height:   1.5,
                  ),
                ),
              ),

              SizedBox(height: sh * 0.018),

              // ── Language list (no scroll) ─────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sw * 0.040),
                child: Column(
                  children: List.generate(_languages.length, (i) {
                    final lang     = _languages[i];
                    final code     = lang['code'] as String;
                    final isActive = _selected == code;
                    final color    = Color(lang['color'] as int);
                    final isLast   = i == _languages.length - 1;

                    return Column(
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _selected = code),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                vertical: sh * 0.016),
                            child: Row(
                              children: [

                                // Symbol circle
                                Container(
                                  width:  sw * 0.116,
                                  height: sw * 0.116,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    lang['symbol'] as String,
                                    style: TextStyle(
                                      fontSize:   sw * 0.044,
                                      fontWeight: FontWeight.w700,
                                      color:      color,
                                    ),
                                  ),
                                ),
                                SizedBox(width: sw * 0.034),

                                // Label + sub
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang['label'] as String,
                                        style: TextStyle(
                                          fontSize:   sw * 0.042,
                                          fontWeight: FontWeight.w600,
                                          color:      AppColors.textDark,
                                        ),
                                      ),
                                      SizedBox(height: sh * 0.002),
                                      Text(
                                        lang['sub'] as String,
                                        style: TextStyle(
                                          fontSize: sw * 0.030,
                                          color:    AppColors.textLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Radio button
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width:  sw * 0.056,
                                  height: sw * 0.056,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    border: Border.all(
                                      color: isActive
                                          ? AppColors.primaryLight
                                          : AppColors.border,
                                      width: isActive ? 2.0 : 1.5,
                                    ),
                                  ),
                                  child: isActive
                                      ? Center(
                                    child: Container(
                                      width:  sw * 0.028,
                                      height: sw * 0.028,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryLight,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Divider
                        if (!isLast)
                          Divider(
                            height:    1,
                            thickness: 1,
                            color:     AppColors.border.withOpacity(0.5),
                          ),
                      ],
                    );
                  }),
                ),
              ),

              const Spacer(),

            ],
          ),
        ),
      ),
    );
  }
}