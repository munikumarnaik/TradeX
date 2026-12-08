import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/gradient_button.dart';
import 'widgets/onboarding_illustrations.dart';

class _PageData {
  const _PageData(this.title, this.highlight, this.body, this.illustration);

  final String title;
  final String highlight;
  final String body;
  final Widget illustration;
}

/// Three-page intro with parallax illustrations and a worm page indicator.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    _PageData(
      'Markets,',
      'alive.',
      'Watch 10 top Indian stocks tick in real time, with smooth price '
          'updates that never get in your way.',
      LiveMarketIllustration(),
    ),
    _PageData(
      'Trade in',
      'a tap.',
      'Place instant market orders at the live price, with smart checks that '
          'keep every order safe.',
      TradeIllustration(),
    ),
    _PageData(
      'Own your',
      'portfolio.',
      'Track holdings and live P&L, starting with ₹10,00,000 of virtual cash. '
          'All the thrill, none of the risk.',
      PortfolioIllustration(),
    ),
  ];

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.lightImpact();
    if (_isLast) {
      widget.onFinished();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                child: Row(
                  children: [
                    const BrandLogo(size: 34),
                    const SizedBox(width: 10),
                    const BrandWordmark(fontSize: 22),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: TextButton(
                        onPressed: _isLast ? null : widget.onFinished,
                        child: const Text(
                          'Skip',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _Page(
                    data: _pages[i],
                    index: i,
                    controller: _controller,
                  ),
                ),
              ),
              _PageDots(controller: _controller, count: _pages.length),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                child: GradientButton(
                  label: _isLast ? 'Get started' : 'Continue',
                  icon: _isLast ? Icons.rocket_launch_rounded : null,
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _headline = TextStyle(
  fontSize: 42,
  height: 1.05,
  fontWeight: FontWeight.w800,
  letterSpacing: -1.2,
);

class _Page extends StatelessWidget {
  const _Page({required this.data, required this.index, required this.controller});

  final _PageData data;
  final int index;
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? controller.page!
            : controller.initialPage.toDouble();
        final delta = (page - index).clamp(-1.0, 1.0);
        final fade = 1 - delta.abs();
        return Opacity(
          opacity: fade.clamp(0.0, 1.0),
          child: Column(
            children: [
              Expanded(
                child: Transform.translate(
                  offset: Offset(-delta * 140, 0), // Illustration moves faster…
                  child: Transform.scale(
                    scale: 1 - delta.abs() * 0.15,
                    // Scales down on short screens instead of overflowing.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 330,
                        height: 320,
                        child: Center(child: data.illustration),
                      ),
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(-delta * 50, 0), // …than the text.
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.title,
                          style: _headline,
                        ),
                        ShaderMask(
                          shaderCallback: (rect) =>
                              AppColors.brandGradient.createShader(rect),
                          child: Text(
                            data.highlight,
                            style: _headline.copyWith(color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          data.body,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.controller, required this.count});

  final PageController controller;
  final int count;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = controller.hasClients && controller.position.haveDimensions
            ? controller.page!
            : controller.initialPage.toDouble();
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: 8 + 24 * (1 - (page - i).abs().clamp(0.0, 1.0)),
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Color.lerp(
                    Colors.white.withValues(alpha: 0.18),
                    AppColors.accentAlt,
                    1 - (page - i).abs().clamp(0.0, 1.0),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
