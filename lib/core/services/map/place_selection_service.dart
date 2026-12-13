import 'package:storypad/core/databases/models/place_db_model.dart';
import 'package:storypad/core/objects/sp_latlng.dart';

/// The rules for a place being picked on a map: whether it still needs its details, which name
/// wins once they're looked up, and whether saving it would change anything. Pure: no DB, no geocoder.
class PlaceSelectionService {
  const PlaceSelectionService._();

  /// Whether [place] still lacks its locality/country.
  static bool needsDetails(PlaceDbModel? place) => place != null && place.locality?.trim().isNotEmpty != true;

  /// [place] with the lookups' details: the geocoder's locality/country/address, and a name — its own,
  /// else the user's name for a place nearby ([saved], from their stories), else the geocoder's.
  /// Always at [place]'s own spot. Null if neither lookup found anything.
  static PlaceDbModel? mergeDetails(PlaceDbModel place, {PlaceDbModel? saved, PlaceDbModel? geocoded}) {
    if (saved == null && geocoded == null) return null;

    final ownName = place.placeName?.trim();
    final name = ownName != null && ownName.isNotEmpty ? ownName : saved?.placeName ?? geocoded?.placeName;
    return (geocoded ?? place).copyWith(latitude: place.latitude, longitude: place.longitude, placeName: name);
  }

  /// Within ~11m on both axes.
  static bool isSameSpot(SpLatLng a, SpLatLng b) {
    const double threshold = 0.0001;
    return (a.latitude - b.latitude).abs() < threshold && (a.longitude - b.longitude).abs() < threshold;
  }

  /// Whether saving [selected] would change the story's [saved] place. [savedWithDetails] is [saved]
  /// with the details looked up when the picker opened (it was saved without them): matching it is
  /// no change either, since opening a story isn't an edit.
  static bool hasChanges(PlaceDbModel selected, PlaceDbModel? saved, {PlaceDbModel? savedWithDetails}) {
    if (saved == null) return true;
    if (savedWithDetails != null && !_differs(selected, savedWithDetails)) return false;
    return _differs(selected, saved);
  }

  /// How far from a renamed place other stories with its old name count as the same place. Wider than
  /// `PlaceDetailsService.namedPlaceRadius`: pins dropped by hand at one place drift apart, and the name has
  /// to match too, so two different places can't be mixed up.
  static const double renameRadius = 100.0;

  /// Whether [a] and [b] are the same place name, case and surrounding spaces aside. Blank is no name.
  static bool isSameName(String? a, String? b) {
    final x = a?.trim().toLowerCase();
    final y = b?.trim().toLowerCase();
    return x != null && x.isNotEmpty && x == y;
  }

  /// The name to offer renaming in other stories when [selected] is saved: [before] (the name the spot had
  /// before the user renamed it, at [beforeSpot]) while [selected] is still that spot with another name.
  /// A change of case counts ("home" → "Home"). Null when there's nothing to offer.
  static String? renamedFrom(PlaceDbModel selected, {required String? before, required SpLatLng? beforeSpot}) {
    final from = before?.trim();
    final to = selected.placeName?.trim();
    if (from == null || from.isEmpty || to == null || to.isEmpty || from == to) return null;
    if (beforeSpot == null || !isSameSpot(beforeSpot, selected.latLng)) return null;
    return from;
  }

  /// Whether a story's place [other] should be renamed along with a place renamed from [from] to [to] at
  /// [spot]: named [from] (case aside), not exactly [to] already, within [renameRadius].
  static bool isRenamedAlong(PlaceDbModel other, {required String from, required String to, required SpLatLng spot}) {
    if (!isSameName(other.placeName, from) || other.placeName?.trim() == to.trim()) return false;
    return spot.distanceTo(other.latLng) <= renameRadius;
  }

  static bool _differs(PlaceDbModel a, PlaceDbModel b) {
    String? text(String? value) {
      final trimmed = value?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    return a.latitude != b.latitude ||
        a.longitude != b.longitude ||
        text(a.placeName) != text(b.placeName) ||
        text(a.locality) != text(b.locality) ||
        text(a.country) != text(b.country) ||
        text(a.address) != text(b.address);
  }
}
