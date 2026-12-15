import 'package:storypad/core/databases/models/asset_db_model.dart';
import 'package:storypad/core/objects/dropbox_user_object.dart';
import 'package:storypad/core/services/backups/backup_service_type.dart';
import 'package:storypad/core/services/logger/app_logger.dart';

/// Renames the Dropbox `cloudDestinations` entries older apps keyed by email
/// to the account's `account_id` ([DropboxUserObject.destinationKey]).
///
/// Only the signed-in account's own email key is renamed. That is safe
/// because those entries were all written while the app's Dropbox
/// "Multi-Workspace OAuth" setting was off, when one email meant exactly one
/// Dropbox account for StoryPad. Other keys (another email, another service)
/// are left alone.
///
/// Runs on startup, on sign-in, and before each media upload step, so
/// email-keyed records synced in from a device still on an older app are
/// renamed too. `updatedAt` is kept: each device renames on its own, and
/// bumping it would re-upload every year's backup file for no real change.
///
/// TODO: remove once no device runs an app that keys Dropbox by email (the
/// release after 2.34.x), e.g. when Data & Backup stops seeing older apps.
class DropboxLegacyDestinationMigrator {
  const DropboxLegacyDestinationMigrator();

  /// [asset] with its [user]-email Dropbox entry moved under the account ID,
  /// or null when there's nothing to rename. When an account-ID entry
  /// already exists it wins, and the email entry is just dropped.
  static AssetDbModel? migrate(AssetDbModel asset, DropboxUserObject user) {
    final serviceId = BackupServiceType.dropbox.id;
    final forService = asset.cloudDestinations[serviceId];
    if (forService == null) return null;
    if (user.email == user.id) return null;

    final legacyEntry = forService[user.email];
    if (legacyEntry == null) return null;

    final renamed = {...forService}..remove(user.email);
    renamed[user.id] ??= legacyEntry;

    return asset.copyWith(cloudDestinations: {...asset.cloudDestinations, serviceId: renamed});
  }

  /// Applies [migrate] to every asset and saves the changed ones. Returns how
  /// many were renamed.
  Future<int> run(DropboxUserObject? user) async {
    if (user == null) return 0;

    final assets = (await AssetDbModel.db.where())?.items ?? const <AssetDbModel>[];
    final migrated = assets.map((asset) => migrate(asset, user)).whereType<AssetDbModel>().toList();
    if (migrated.isEmpty) return 0;

    // No callbacks: this is bookkeeping, not a user edit, so it mustn't
    // trigger an auto-sync on its own.
    await AssetDbModel.db.setAll(migrated, runCallbacks: false);
    AppLogger.d('DropboxLegacyDestinationMigrator renamed ${migrated.length} email-keyed asset entries');
    return migrated.length;
  }

  /// [run], but never throws: a failed rename only means some media looks
  /// pending for now, and the next run retries it.
  Future<void> runSafely(DropboxUserObject? user) async {
    try {
      await run(user);
    } catch (e) {
      AppLogger.d('DropboxLegacyDestinationMigrator failed: $e');
    }
  }
}
