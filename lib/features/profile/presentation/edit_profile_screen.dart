import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/domain/auth_failure.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../application/profile_providers.dart';
import '../data/photo_processor.dart';
import '../domain/profile_validators.dart';
import '../domain/qatar_area.dart';
import '../domain/user_profile.dart';
import 'widgets/profile_widgets.dart';

/// Edit the public profile: photo, name, city, bio. Email and phone are
/// private and live in Account and security.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PublicProfile?> profile = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileEdit)),
      body: SafeArea(
        child: switch (profile) {
          AsyncData<PublicProfile?>(:final PublicProfile? value)
              when value != null =>
            _EditProfileForm(profile: value),
          AsyncError<PublicProfile?>() => ErrorView(
            onRetry: () => ref.invalidate(myProfileProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm({required this.profile});

  final PublicProfile profile;

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends ConsumerState<_EditProfileForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.profile.displayName,
  );
  late final TextEditingController _bio = TextEditingController(
    text: widget.profile.bio ?? '',
  );
  late QatarArea? _city = widget.profile.city;
  bool _busy = false;
  bool _photoBusy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updatePublicProfile(
            uid: widget.profile.uid,
            displayName: _name.text,
            city: _city!,
            bio: _bio.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.saved)));
      context.pop();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final XFile? file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2048,
    );
    if (file == null) return;
    setState(() {
      _photoBusy = true;
      _error = null;
    });
    try {
      final Uint8List? jpeg = await PhotoProcessor.prepareAvatar(
        await file.readAsBytes(),
      );
      if (jpeg == null) {
        if (mounted) setState(() => _error = l10n.photoInvalid);
        return;
      }
      await ref
          .read(profileRepositoryProvider)
          .uploadPhoto(uid: widget.profile.uid, jpeg: jpeg);
      ref.invalidate(photoUrlProvider);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _photoBusy = true);
    try {
      await ref.read(profileRepositoryProvider).removePhoto(widget.profile.uid);
      ref.invalidate(photoUrlProvider);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  void _photoMenu() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.photoFromGallery),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.photoFromCamera),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (widget.profile.photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.photoRemove),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _removePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? photoPath = ref.watch(myProfileProvider).value?.photoPath;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          Center(
            child: Stack(
              alignment: AlignmentDirectional.bottomEnd,
              children: <Widget>[
                ProfileAvatar(
                  name: _name.text,
                  photoPath: photoPath,
                  radius: 48,
                ),
                if (_photoBusy)
                  const Positioned.fill(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  IconButton.filledTonal(
                    tooltip: l10n.photoChange,
                    onPressed: _photoMenu,
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.photoPrivacyNote,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            maxLength: ProfileValidators.nameMax,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.profileNameLabel,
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
          InlineError(_error),
          const SizedBox(height: 24),
          BusyButton(label: l10n.save, busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
