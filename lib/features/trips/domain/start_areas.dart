import '../../../shared/utils/localized_text.dart';
import '../../profile/domain/qatar_area.dart';
import 'place.dart';

/// Start areas for the "I'm Going" wizard (SPEC 8, step 5): Qatar
/// municipalities, the same ids the backend accepts (functions/src/config.ts
/// QATAR_AREAS and AREA_NAMES). Approximate only: never a street or a home.
abstract final class StartAreas {
  static const Map<QatarArea, LocalizedText> _names =
      <QatarArea, LocalizedText>{
        QatarArea.doha: LocalizedText(ar: 'الدوحة', en: 'Doha'),
        QatarArea.alRayyan: LocalizedText(ar: 'الريان', en: 'Al Rayyan'),
        QatarArea.alWakrah: LocalizedText(ar: 'الوكرة', en: 'Al Wakrah'),
        QatarArea.alKhor: LocalizedText(ar: 'الخور', en: 'Al Khor'),
        QatarArea.alShamal: LocalizedText(ar: 'الشمال', en: 'Al Shamal'),
        QatarArea.ummSalal: LocalizedText(ar: 'أم صلال', en: 'Umm Salal'),
        QatarArea.alDaayen: LocalizedText(ar: 'الضعاين', en: 'Al Daayen'),
        QatarArea.alShahaniya: LocalizedText(
          ar: 'الشحانية',
          en: 'Al Shahaniya',
        ),
      };

  static final List<Area> all = <Area>[
    for (final QatarArea a in QatarArea.values)
      Area(id: a.id, name: _names[a]!),
  ];

  static Area? byId(String? id) {
    for (final Area a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}
