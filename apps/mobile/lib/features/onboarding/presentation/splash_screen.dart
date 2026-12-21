import 'package:flutter/material.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.38, 0.78, 1],
            colors: [
              StudyColors.darkNavy,
              Color(0xFF102D5A),
              StudyColors.royalBlue,
              Color(0xFF0D9488),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: StudySpace.xl,
                ),
                child: Column(
                  children: [
                    SizedBox(height: height * 0.10),
                    Text(
                      l10n.splashEnglishTitle,
                      textAlign: TextAlign.center,
                      style:
                          Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.9, end: 1),
                      duration: const Duration(milliseconds: 850),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: ((value - 0.9) * 10).clamp(0, 1),
                        child: Transform.scale(scale: value, child: child),
                      ),
                      child: Container(
                        key: const Key('splashBrandIcon'),
                        width: 188,
                        height: 188,
                        padding: const EdgeInsetsDirectional.all(25),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [
                              Colors.white.withValues(alpha: 0.24),
                              StudyColors.cyan.withValues(alpha: 0.14),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(38),
                          border: Border.all(
                            color: const Color(0xFF8BF5F0),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: StudyColors.cyan.withValues(alpha: 0.45),
                              blurRadius: 38,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            Color(0xFFC4FFFF),
                            BlendMode.srcIn,
                          ),
                          child: Image.asset(
                            'assets/branding/al-daheeh-icon-v1.png',
                            fit: BoxFit.contain,
                            semanticLabel: l10n.splashProductTitle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: StudySpace.xl),
                    Text(
                      l10n.splashProductTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: StudySpace.xs),
                    Text(
                      l10n.splashTagline,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: const Color(0xFFB2F2F2),
                          ),
                    ),
                    const Spacer(flex: 2),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(StudyRadius.control),
                      child: const LinearProgressIndicator(
                        minHeight: 5,
                        backgroundColor: Color(0x5569DAD9),
                        color: Color(0xFF52E5DD),
                      ),
                    ),
                    const SizedBox(height: StudySpace.sm),
                    Text(
                      l10n.splashLoading,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                    const SizedBox(height: StudySpace.xl),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
