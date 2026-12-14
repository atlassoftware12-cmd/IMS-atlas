import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/licence/licence_service.dart';
import 'package:atlasims/core/theme/app_colors.dart';
import 'package:atlasims/core/theme/app_typography.dart';
import 'package:atlasims/core/update/update_dialog.dart';
import 'package:atlasims/core/utils/app_constants.dart';
import 'package:atlasims/core/widgets/motion.dart';
import 'package:atlasims/features/settings/bloc/settings_bloc.dart';
import 'package:atlasims/features/settings/bloc/settings_event.dart';
import 'package:atlasims/features/settings/repositories/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> _open(BuildContext context, String? url) async {
  if (url == null || url.isEmpty) return;
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text("Couldn't open the browser. Link copied: $url")),
    );
  }
}

/// Shows the app only while the licence is active: the sign-up form on
/// first run, the lock screen once the trial or licence has ended, and a
/// slim banner for the trial, renewal or a new version.
class LicenceGate extends StatefulWidget {
  const LicenceGate({
    super.key,
    required this.service,
    required this.child,
    this.navigatorKey,
  });

  final LicenceService service;
  final Widget child;

  /// The app's navigator. The gate sits above it, so dialogs opened from
  /// the banner need its context.
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<LicenceGate> createState() => _LicenceGateState();
}

class _LicenceGateState extends State<LicenceGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Re-check when the app comes back to the front, so a payment you
  // recorded shows up without restarting.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.service.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final s = widget.service;
        final Widget page = switch (s.status) {
          LicenceStatus.unregistered => _RegisterPage(service: s),
          LicenceStatus.expired ||
          LicenceStatus.blocked => _LockedPage(service: s),
          LicenceStatus.active => _WithBanner(
            service: s,
            navigatorKey: widget.navigatorKey,
            child: widget.child,
          ),
        };
        return AnimatedSwitcher(
          duration: Motion.of(context, Motion.base),
          child: KeyedSubtree(key: ValueKey(s.status), child: page),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- banner

class _WithBanner extends StatelessWidget {
  const _WithBanner({
    required this.service,
    required this.child,
    this.navigatorKey,
  });

  final LicenceService service;
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    final l = service.licence;
    final days = service.daysLeft;
    String? text;
    String? action;
    String? url;

    if (l != null && l.isTrial) {
      text = days <= 1
          ? 'Free trial ends today'
          : 'Free trial · $days days left';
      action = 'Buy licence';
      url = l.contactUrl;
    } else if (l != null && days <= 15) {
      text = 'Your licence ends in $days day${days == 1 ? '' : 's'}';
      action = 'Renew';
      url = l.contactUrl;
    } else if (service.updateAvailable) {
      text = 'New version ${l!.latestVersion} available';
      action = 'Update now';
      url = null;
    }
    if (text == null) return child;
    // While on trial, an update notice still matters: mention it too.
    if (l!.isTrial && service.updateAvailable) {
      text = '$text · new version ${l.latestVersion} available';
      action = 'Update now';
      url = null;
    }

    return Column(
      children: [
        Material(
          color: context.palette.bannerBg,
          shape: Border(bottom: BorderSide(color: context.palette.border)),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 36,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Icon(
                    Icons.verified_outlined,
                    size: 16,
                    color: context.palette.navAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.bannerText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => url == null
                        ? showUpdateDialog(
                            navigatorKey?.currentContext ?? context,
                            l,
                          )
                        : _open(context, url),
                    style: TextButton.styleFrom(
                      foregroundColor: context.palette.navAccent,
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                            decorationColor: context.palette.navAccent,
                          ),
                    ),
                    child: Text(action!),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- shared frame

/// Navy, full-screen backdrop with a centred card, used by both screens.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      body: ColoredBox(
        color: p.background,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: FadeSlideIn(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/branding/logo_mark.png',
                            width: 40,
                            height: 40,
                          ),
                          const SizedBox(width: 12),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'ATLAS',
                                  style: TextStyle(color: p.navStrong),
                                ),
                                TextSpan(
                                  text: ' IMS',
                                  style: TextStyle(color: p.navAccent),
                                ),
                              ],
                            ),
                            style: const TextStyle(
                              fontFamily: AppTypography.monoFamily,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Card(
                        margin: EdgeInsets.zero,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                          side: BorderSide(color: p.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                          child: child,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'by ${AppConstants.developerName}',
                        style: TextStyle(color: p.textTertiary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- register

class _RegisterPage extends StatefulWidget {
  const _RegisterPage({required this.service});
  final LicenceService service;

  @override
  State<_RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<_RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _shop = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _shop, _phone, _email, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Read before the await: this page goes away once registered.
    final settingsBloc = context.read<SettingsBloc>();
    try {
      await widget.service.register(
        name: _name.text,
        shop: _shop.text,
        phone: _phone.text,
        email: _email.text,
        address: _address.text,
      );
      await _fillStoreDetails(settingsBloc);
    } on LicenceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Uses the shop name, phone and address just typed as the store details
  /// (Settings and the top of every bill), unless they were already set.
  Future<void> _fillStoreDetails(SettingsBloc bloc) async {
    final repo = sl<SettingsRepository>();
    final current = (await repo.getSettings()).fold((_) => null, (s) => s);
    if (current == null) return;
    final shop = _shop.text.trim();
    final phone = _phone.text.trim();
    final address = _address.text.trim();
    final untouched =
        current.storeName == AppConstants.defaultStoreName ||
        current.storeName.trim().isEmpty;
    final updated = current.copyWith(
      storeName: untouched && shop.isNotEmpty ? shop : current.storeName,
      storePhone: (current.storePhone ?? '').isEmpty && phone.isNotEmpty
          ? phone
          : current.storePhone,
      storeAddress: (current.storeAddress ?? '').isEmpty && address.isNotEmpty
          ? address
          : current.storeAddress,
    );
    if (updated == current) return;
    bloc.add(SaveSettingsEvent(updated));
  }

  String? _required(String? v, String what) =>
      (v == null || v.trim().isEmpty) ? 'Enter $what' : null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    InputDecoration deco(String label, IconData icon, {String? hint}) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 20),
        );

    return _Frame(
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome! Set up your shop',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Free for 14 days, no payment needed. We use these details '
                'to activate and support your licence.',
                style: TextStyle(color: p.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _shop,
                decoration: deco(
                  'Shop or business name',
                  Icons.storefront_outlined,
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.organizationName],
                validator: (v) => _required(v, 'your shop name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: deco('Your name', Icons.person_outline),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: (v) => _required(v, 'your name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                decoration: deco(
                  'Phone',
                  Icons.call_outlined,
                  hint: '98XXXXXXXX',
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  return digits.length < 7 ? 'Enter a phone number' : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                decoration: deco(
                  'Gmail',
                  Icons.mail_outline,
                  hint: 'you@gmail.com',
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: (v) {
                  final t = (v ?? '').trim();
                  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)
                      ? null
                      : 'Enter a valid email, like you@gmail.com';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                decoration: deco('Address (optional)', Icons.place_outlined),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 8),
              Text(
                'Already used AtlasIMS? Enter the same Gmail to continue '
                'your licence.',
                style: TextStyle(color: p.textTertiary, fontSize: 12),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Start 14-day free trial'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Needs internet once. After that AtlasIMS works offline.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textTertiary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- locked

class _LockedPage extends StatelessWidget {
  const _LockedPage({required this.service});
  final LicenceService service;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = service.licence!;
    final blocked = service.status == LicenceStatus.blocked;
    final money = NumberFormat.decimalPattern('en_IN').format(l.priceNpr);
    final ended = DateFormat('d MMM yyyy').format(l.expiresAt);

    return _Frame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: (blocked ? AppColors.danger : AppColors.warning)
                    .withValues(alpha: 0.12),
              ),
              child: Icon(
                blocked ? Icons.block : Icons.lock_clock_outlined,
                color: blocked ? AppColors.danger : AppColors.warning,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            blocked
                ? 'This licence is paused'
                : l.isTrial
                ? 'Your free trial has ended'
                : 'Your licence has ended',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            blocked
                ? 'Please contact ATLAS Software Nepal to continue.'
                : 'Ended on $ended. Your products and sales are safe on this '
                      'device and open again as soon as you renew.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 18),
          if (!blocked)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.brandSoft,
                borderRadius: BorderRadius.zero,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rs $money / year',
                    style: TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.heading,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(l.payInfo, style: const TextStyle(height: 1.4)),
                ],
              ),
            ),
          const SizedBox(height: 14),
          _Row('Shop', l.shop),
          _Row('Gmail', l.email),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _open(context, l.contactUrl),
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: const Text('Contact us to pay'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: service.checking ? null : service.refresh,
              icon: service.checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: const Text("I've paid · check again"),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: TextStyle(color: context.palette.textTertiary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
