import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../application/profile_providers.dart';
import '../../domain/qatar_area.dart';
import '../../../../shared/widgets/screen_image.dart';

extension QatarAreaName on AppLocalizations {
  String area(QatarArea area) => areaName(area.id);
}

/// Dropdown of Qatar municipalities.
class AreaField extends StatelessWidget {
  const AreaField({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
  });

  final QatarArea? value;
  final ValueChanged<QatarArea?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<QatarArea>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.location_city),
      ),
      items: <DropdownMenuItem<QatarArea>>[
        for (final QatarArea area in QatarArea.values)
          DropdownMenuItem<QatarArea>(
            value: area,
            child: Text(l10n.area(area)),
          ),
      ],
      onChanged: onChanged,
      validator: (QatarArea? v) => v == null ? l10n.fieldRequired : null,
    );
  }
}

/// Round profile photo, or the first letter of the name.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({
    required this.name,
    this.photoPath,
    this.radius = 32,
    super.key,
  });

  final String name;
  final String? photoPath;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? url = photoPath == null
        ? null
        : ref.watch(photoUrlProvider(photoPath!)).value;
    final String initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first;
    return CircleAvatar(
      radius: radius,
      foregroundImage: url == null
          ? null
          : screenImage(context, url, width: radius * 2),
      child: Text(initial, style: TextStyle(fontSize: radius * 0.8)),
    );
  }
}
