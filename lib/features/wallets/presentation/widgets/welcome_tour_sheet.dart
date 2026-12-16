import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/localization_helper.dart';
import '../../../../core/widgets/tactile_card.dart';
import '../../../../l10n/app_localizations.dart';

/// Panduan Singkat Awal (3 kartu geser) yang muncul sekali saat pertama kali buka
/// atau dapat diputar ulang kapan saja dari Pusat Bantuan & Panduan.
class WelcomeTourSheet extends StatefulWidget {
  const WelcomeTourSheet({
    this.isReplay = false,
    super.key,
  });

  final bool isReplay;

  static Future<void> show(
    BuildContext context, {
    bool isReplay = false,
  }) {
    return AppMotion.showSmoothBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: isReplay,
      enableDrag: isReplay,
      builder: (_) => WelcomeTourSheet(isReplay: isReplay),
    );
  }

  @override
  State<WelcomeTourSheet> createState() => _WelcomeTourSheetState();
}

class _WelcomeTourSheetState extends State<WelcomeTourSheet> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextOrFinish() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color accent = AppColors.accent(context);

    final List<({IconData icon, Color color, String title, String body})> slides =
        <({IconData icon, Color color, String title, String body})>[
      (
        icon: LucideIcons.circlePlus,
        color: accent,
        title: l10n.welcomeTourSlide1Title,
        body: l10n.welcomeTourSlide1Body,
      ),
      (
        icon: LucideIcons.users,
        color: AppColors.positive(context),
        title: l10n.welcomeTourSlide2Title,
        body: l10n.welcomeTourSlide2Body,
      ),
      (
        icon: LucideIcons.shieldCheck,
        color: AppColors.mutation(context),
        title: l10n.welcomeTourSlide3Title,
        body: l10n.welcomeTourSlide3Body,
      ),
    ];

    final bool isLast = _currentPage == slides.length - 1;
    final String primaryLabel = isLast
        ? (widget.isReplay ? l10n.welcomeTourDoneBtn : l10n.welcomeTourStartBtn)
        : l10n.welcomeTourNextBtn;

    return PopScope(
      canPop: widget.isReplay,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.welcomeTourBadge,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                    ),
                  ),
                  TextButton(
                    key: const Key('welcome_tour_skip_btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.skip),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 220,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (int index) =>
                      setState(() => _currentPage = index),
                  itemBuilder: (BuildContext ctx, int index) {
                    final ({
                      IconData icon,
                      Color color,
                      String title,
                      String body,
                    }) slide = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: TactileCard(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: AppColors.surfaceSecondary(ctx),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: slide.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: slide.color.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Icon(
                                slide.icon,
                                size: 22,
                                color: slide.color,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              slide.title,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              slide.body,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary(ctx),
                                    height: 1.45,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(slides.length, (int i) {
                  final bool active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active ? accent : AppColors.border(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('welcome_tour_next_btn'),
                onPressed: _nextOrFinish,
                child: Text(primaryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
