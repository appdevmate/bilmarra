import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../core/errors/app_failure.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../../invites/data/invites_repository.dart' show cleanInviteCode;
import '../application/profile_providers.dart';
import '../domain/policy.dart';
import '../domain/profile_validators.dart';
import '../domain/qatar_area.dart';
import '../domain/user_profile.dart';
import 'widgets/profile_widgets.dart';
import 'sign_out_dialog.dart';

/// One-time profile after the first sign-in: name, city, language, short
/// bio, 18+ confirmation and acceptance of the three policies (SPEC 5).
/// The backend (createProfile) records the policy versions and the time.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _bio = TextEditingController();
  final TextEditingController _invite = TextEditingController();
  QatarArea? _city;
  String? _language;
  bool _adult = false;
  bool _policies = false;
  bool _showTickErrors = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _invite.dispose();
    super.dispose();
  }

  Future<void> _submit(PolicyVersions versions) async {
    final bool fieldsOk = _form.currentState!.validate();
    setState(() => _showTickErrors = true);
    if (_busy || !fieldsOk || !_adult || !_policies) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    // The router leaves this page as soon as the profile exists.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool inviteKnown = await ref
          .read(profileRepositoryProvider)
          .createProfile(
            NewProfile(
              displayName: _name.text,
              city: _city!,
              preferredLanguage:
                  _language ?? Localizations.localeOf(context).languageCode,
              bio: _bio.text,
              ageConfirmed18: _adult,
              acceptedPolicies: versions.toJson(),
              inviteCode: cleanInviteCode(_invite.text),
            ),
          );
      if (!inviteKnown) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.inviteCodeUnknown)));
      }
      // The profile stream updates and the router moves on.
    } on AppFailure catch (e) {
      if (!mounted) return;
      if (e.code == AppFailureCode.policyOutdated) {
        ref.invalidate(policyVersionsProvider);
        setState(() => _policies = false);
      }
      setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PolicyVersions> versions = ref.watch(
      policyVersionsProvider,
    );
    final String language =
        _language ??
        (ref.watch(localeControllerProvider) ?? kSupportedLocales.first)
            .languageCode;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.completeProfileTitle),
        automaticallyImplyLeading: false,
        actions: <Widget>[
          TextButton(
            onPressed: _busy ? null : () => confirmSignOut(context, ref),
            child: Text(l10n.signOut),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (versions) {
          AsyncData<PolicyVersions>(:final PolicyVersions value) => Form(
            key: _form,
            // Not a lazy list: a field that is scrolled away must still be
            // checked when the user taps Save.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.completeProfileBody),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const <String>[AutofillHints.name],
                    maxLength: ProfileValidators.nameMax,
                    decoration: InputDecoration(
                      labelText: l10n.profileNameLabel,
                      helperText: l10n.profileNameHelper,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: (String? v) => l10n.profileField(
                      ProfileValidators.displayName(v),
                      max: ProfileValidators.nameMax,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AreaField(
                    value: _city,
                    label: l10n.profileCityLabel,
                    onChanged: (QatarArea? v) => setState(() => _city = v),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.profileCountry,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.settingsLanguage,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: <ButtonSegment<String>>[
                      ButtonSegment<String>(
                        value: 'ar',
                        label: Text(l10n.languageArabic),
                      ),
                      ButtonSegment<String>(
                        value: 'en',
                        label: Text(l10n.languageEnglish),
                      ),
                    ],
                    selected: <String>{language},
                    onSelectionChanged: (Set<String> s) =>
                        setState(() => _language = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _bio,
                    maxLines: 3,
                    maxLength: ProfileValidators.bioMax,
                    decoration: InputDecoration(
                      labelText: l10n.profileBioLabel,
                      helperText: l10n.profileBioHelper,
                      alignLabelWithHint: true,
                    ),
                    validator: (String? v) => l10n.profileField(
                      ProfileValidators.bio(v),
                      max: ProfileValidators.bioMax,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _invite,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: l10n.inviteCodeField,
                      helperText: l10n.inviteCodeHelper,
                      prefixIcon: const Icon(Icons.group_add_outlined),
                    ),
                    validator: (String? v) =>
                        (v ?? '').trim().isEmpty || cleanInviteCode(v!) != null
                        ? null
                        : l10n.inviteCodeInvalid,
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: _adult,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.profileAgeConfirm),
                    subtitle: _showTickErrors && !_adult
                        ? Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.profileAgeRequired,
                              style: TextStyle(color: scheme.error),
                            ),
                          )
                        : null,
                    onChanged: (bool? v) => setState(() => _adult = v ?? false),
                  ),
                  CheckboxListTile(
                    value: _policies,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.profilePoliciesConfirm),
                    subtitle: _showTickErrors && !_policies
                        ? Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.profilePoliciesRequired,
                              style: TextStyle(color: scheme.error),
                            ),
                          )
                        : null,
                    onChanged: (bool? v) =>
                        setState(() => _policies = v ?? false),
                  ),
                  Wrap(
                    children: <Widget>[
                      for (final PolicyType type in PolicyType.values)
                        TextButton(
                          onPressed: () => context.push(AppRoutes.policy(type)),
                          child: Text(l10n.policyTitle(type.name)),
                        ),
                    ],
                  ),
                  InlineError(_error),
                  const SizedBox(height: 16),
                  BusyButton(
                    label: l10n.completeProfileSubmit,
                    busy: _busy,
                    onPressed: () => _submit(value),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.helpNew),
                    child: Text(l10n.completeProfileWrite),
                  ),
                ],
              ),
            ),
          ),
          AsyncError<PolicyVersions>() => ErrorView(
            onRetry: () => ref.invalidate(policyVersionsProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}
