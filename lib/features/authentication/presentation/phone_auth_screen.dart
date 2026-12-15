import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/digits.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/account_controller.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_user.dart';
import '../domain/auth_validators.dart';
import '../domain/phone_verification.dart';
import 'auth_messages.dart';

/// Phone number + 6-digit code. Used to sign in, or to add a phone number
/// to the signed-in account ([PhoneFlow.link]).
///
/// No real SMS is sent until the owner approves a real Firebase project and
/// the Blaze plan. In test mode the code is shown in the Emulator UI.
class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({this.flow = PhoneFlow.signIn, super.key});

  final PhoneFlow flow;

  static const Duration resendCooldown = Duration(seconds: 60);

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _code = TextEditingController();
  PhoneCodeSent? _sent;
  String? _phoneE164;
  bool _busy = false;
  String? _error;
  int _cooldown = 0;
  Timer? _timer;
  bool _finished = false;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = PhoneAuthScreen.resendCooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _run(Future<void> Function(AuthRepository repo) action) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(ref.read(authRepositoryProvider));
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (_busy) return;
    if (!resend && !_form.currentState!.validate()) return;
    final String phone = resend
        ? _phoneE164!
        : AuthValidators.toQatarE164(_phone.text)!;
    await _run((AuthRepository repo) async {
      final PhoneVerificationStart result = await repo.startPhoneVerification(
        phoneE164: phone,
        flow: widget.flow,
        resendToken: resend ? _sent?.resendToken : null,
      );
      if (!mounted) return;
      switch (result) {
        case PhoneCodeSent():
          setState(() {
            _sent = result;
            _phoneE164 = phone;
          });
          _startCooldown();
        case PhoneAutoVerified():
          _done();
      }
    });
  }

  Future<void> _confirm() async {
    if (_busy || !_form.currentState!.validate()) return;
    await _run((AuthRepository repo) async {
      await repo.confirmPhoneCode(
        verificationId: _sent!.verificationId,
        smsCode: normalizeDigits(_code.text.trim()),
        flow: widget.flow,
      );
      _done();
    });
  }

  void _done() {
    // Sign-in: the router moves on. Link: update the verification level and
    // go back to the account screen (once, even if Android verifies late).
    if (widget.flow != PhoneFlow.link || !mounted || _finished) return;
    _finished = true;
    unawaited(ref.read(accountControllerProvider).refreshVerificationQuietly());
    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.phoneAdded)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.flow == PhoneFlow.link) {
      // Android can verify the number by itself after the code was sent.
      ref.listen<AsyncValue<AuthUser?>>(authStateProvider, (
        AsyncValue<AuthUser?>? previous,
        AsyncValue<AuthUser?> next,
      ) {
        final bool hadPhone = previous?.value?.hasPhone ?? false;
        if (!hadPhone && (next.value?.hasPhone ?? false)) _done();
      });
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool testMode = ref.watch(authRepositoryProvider).usesTestAccounts;
    final bool codeStep = _sent != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.flow == PhoneFlow.link
              ? l10n.phoneAddTitle
              : l10n.authContinuePhone,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              if (testMode) ...<Widget>[
                const TestServerBanner(),
                const SizedBox(height: 16),
              ],
              if (!codeStep) ...<Widget>[
                Text(l10n.phoneEnterBody),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  autofillHints: const <String>[
                    AutofillHints.telephoneNumberNational,
                  ],
                  inputFormatters: <TextInputFormatter>[
                    LengthLimitingTextInputFormatter(16),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.phoneLabel,
                    hintText: l10n.phoneHint,
                    prefixText: l10n.phonePrefix,
                    prefixIcon: const Icon(Icons.phone_iphone),
                  ),
                  validator: (String? v) =>
                      l10n.authField(AuthValidators.qatarPhone(v)),
                  onFieldSubmitted: (_) => _sendCode(),
                ),
                InlineError(_error),
                const SizedBox(height: 24),
                BusyButton(
                  label: l10n.phoneSendCode,
                  busy: _busy,
                  onPressed: _sendCode,
                ),
              ] else ...<Widget>[
                Text(l10n.phoneCodeSentTo('\u2066$_phoneE164\u2069')),
                if (testMode) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    l10n.phoneTestCodeHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  autofillHints: const <String>[AutofillHints.oneTimeCode],
                  inputFormatters: <TextInputFormatter>[
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.phoneCodeLabel,
                    prefixIcon: const Icon(Icons.pin_outlined),
                  ),
                  validator: (String? v) =>
                      l10n.authField(AuthValidators.smsCode(v)),
                  onFieldSubmitted: (_) => _confirm(),
                ),
                InlineError(_error),
                const SizedBox(height: 24),
                BusyButton(
                  label: l10n.phoneConfirm,
                  busy: _busy,
                  onPressed: _confirm,
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: <Widget>[
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _sent = null;
                              _code.clear();
                              _error = null;
                            }),
                      child: Text(l10n.phoneChangeNumber),
                    ),
                    TextButton(
                      onPressed: _busy || _cooldown > 0
                          ? null
                          : () => _sendCode(resend: true),
                      child: Text(
                        _cooldown > 0
                            ? l10n.resendIn(_cooldown)
                            : l10n.phoneResendCode,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
