import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:women_sos/providers/language_provider.dart';

class SafetyTipsScreen extends ConsumerWidget {
  const SafetyTipsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentLang = ref.watch(languageProvider);

    final List<Map<String, dynamic>> tips = [
      {
        "title": "Stay Aware",
        "desc": "Always be aware of your surroundings. Avoid using your phone or headphones in isolated areas.",
        "icon": Icons.visibility_rounded,
        "color": Colors.blueAccent
      },
      {
        "title": "Trust Your Instincts",
        "desc": "If a situation feels wrong, it probably is. Don't hesitate to leave or seek help immediately.",
        "icon": Icons.psychology_rounded,
        "color": Colors.purpleAccent
      },
      {
        "title": "Share Your Route",
        "desc": "Before traveling, share your route and estimated arrival time with a trusted contact.",
        "icon": Icons.share_location_rounded,
        "color": Colors.teal
      },
      {
        "title": "Emergency SOS",
        "desc": "Keep your phone accessible and know how to trigger the SOS alert quickly.",
        "icon": Icons.sos_rounded,
        "color": theme.colorScheme.primary
      },
      {
        "title": "Carry Self-Defense",
        "desc": "Consider carrying pepper spray or a safety whistle and know how to use them effectively.",
        "icon": Icons.security_rounded,
        "color": Colors.orangeAccent
      },
      {
        "title": "Stay in Light",
        "desc": "Wait for public transport in well-lit, populated areas. Avoid walking in dark alleys.",
        "icon": Icons.lightbulb_rounded,
        "color": Colors.amber.shade800
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(AppTranslations.tr('safety_tips', currentLang)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Text(
              AppTranslations.tr('safety_tips', currentLang),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Text(
              "Simple habits that can keep you safe in any situation.",
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: tips.length,
              itemBuilder: (context, index) {
                final tip = tips[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            color: tip['color'],
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: (tip['color'] as Color).withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(tip['icon'], color: tip['color'], size: 24),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tip['title'],
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          tip['desc'],
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
