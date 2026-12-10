import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme.dart';
import '../screens/orders/trading_account.dart';
import '../screens/profile/app_preferences.dart';

class StartupScreen extends ConsumerStatefulWidget {
  const StartupScreen({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends ConsumerState<StartupScreen> {
  late final Timer _logoTimer;
  var _minimumElapsed = false;
  var _restored = false;

  @override
  void initState() {
    super.initState();
    _logoTimer = Timer(const Duration(milliseconds: 2000), () {
      setState(() => _minimumElapsed = true);
    });
    unawaited(_restoreWorkspace());
  }

  Future<void> _restoreWorkspace() async {
    try {
      await Future.wait<Object?>([
        ref.read(appPreferencesProvider.future),
        ref.read(tradingProvider.future),
      ]);
    } catch (_) {
      // The account screens expose the provider's error and retry action.
    }
    if (mounted) setState(() => _restored = true);
  }

  @override
  void dispose() {
    _logoTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240),
    child: _minimumElapsed && _restored ? widget.child : const _SplashView(),
  );
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.deskColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -.15),
              radius: .82,
              colors: [
                Color.alphaBlend(
                  colors.blue.withValues(alpha: dark ? .14 : .07),
                  colors.background,
                ),
                colors.background,
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: colors.blue.withValues(
                              alpha: dark ? .22 : .13,
                            ),
                            blurRadius: 34,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: 160,
                          height: 160,
                          fit: BoxFit.contain,
                          cacheWidth: 512,
                          semanticLabel: '021Trade logo',
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      'Loading workspace',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!reduceMotion) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: 104,
                        child: LinearProgressIndicator(
                          color: colors.blue,
                          backgroundColor: colors.blue.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(3),
                          minHeight: 3,
                        ),
                      ),
                    ],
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
