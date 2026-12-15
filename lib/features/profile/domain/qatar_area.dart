/// Qatar municipalities, used for the profile city and saved addresses.
/// IDs are stored in Firestore. Keep in sync with firestore.rules (isArea)
/// and functions/src/config.ts (QATAR_AREAS).
enum QatarArea {
  doha('doha'),
  alRayyan('al_rayyan'),
  alWakrah('al_wakrah'),
  alKhor('al_khor'),
  alShamal('al_shamal'),
  ummSalal('umm_salal'),
  alDaayen('al_daayen'),
  alShahaniya('al_shahaniya');

  const QatarArea(this.id);

  final String id;

  static QatarArea? fromId(String? id) {
    for (final QatarArea area in values) {
      if (area.id == id) return area;
    }
    return null;
  }
}
