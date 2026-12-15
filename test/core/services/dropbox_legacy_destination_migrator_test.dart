import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/databases/models/asset_db_model.dart';
import 'package:storypad/core/objects/dropbox_user_object.dart';
import 'package:storypad/core/services/backups/backup_service_type.dart';
import 'package:storypad/core/services/backups/dropbox_legacy_destination_migrator.dart';
import 'package:storypad/core/types/asset_type.dart';

const _email = 'thea@example.com';
const _accountId = 'dbid:AAA';

final _dropbox = BackupServiceType.dropbox.id;
final _drive = BackupServiceType.google_drive.id;
final _updatedAt = DateTime(2026, 3, 4);

final _user = DropboxUserObject(
  id: _accountId,
  email: _email,
  displayName: 'Thea',
  photoUrl: null,
  accessToken: 'access',
  refreshToken: 'refresh',
  accessTokenExpiresAt: DateTime(2027, 1, 1),
  autoBackupEnabled: true,
);

AssetDbModel _asset(Map<String, Map<String, Map<String, String>>> cloudDestinations) {
  return AssetDbModel(
    id: 1,
    originalSource: 'images/1.jpg',
    cloudDestinations: cloudDestinations,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: _updatedAt,
    lastSavedDeviceId: null,
    permanentlyDeletedAt: null,
    type: AssetType.image,
    tags: null,
  );
}

Map<String, String> _entry(String fileId) => {'file_id': fileId, 'file_name': '1.jpg'};

void main() {
  group('DropboxLegacyDestinationMigrator.migrate', () {
    test('moves the email-keyed entry under the account ID', () {
      final migrated = DropboxLegacyDestinationMigrator.migrate(
        _asset({
          _dropbox: {_email: _entry('id:legacy')},
        }),
        _user,
      );

      expect(migrated?.cloudDestinations[_dropbox], {_accountId: _entry('id:legacy')});
    });

    test('keeps updatedAt, so the rename alone does not re-upload backups', () {
      final migrated = DropboxLegacyDestinationMigrator.migrate(
        _asset({
          _dropbox: {_email: _entry('id:legacy')},
        }),
        _user,
      );

      expect(migrated?.updatedAt, _updatedAt);
    });

    test('drops the email entry when an account-ID entry already exists', () {
      final migrated = DropboxLegacyDestinationMigrator.migrate(
        _asset({
          _dropbox: {_email: _entry('id:legacy'), _accountId: _entry('id:current')},
        }),
        _user,
      );

      expect(migrated?.cloudDestinations[_dropbox], {_accountId: _entry('id:current')});
    });

    test('leaves another email and other services untouched', () {
      final migrated = DropboxLegacyDestinationMigrator.migrate(
        _asset({
          _dropbox: {_email: _entry('id:legacy'), 'other@example.com': _entry('id:other')},
          _drive: {_email: _entry('drive-file')},
        }),
        _user,
      );

      expect(migrated?.cloudDestinations[_dropbox], {
        'other@example.com': _entry('id:other'),
        _accountId: _entry('id:legacy'),
      });
      expect(migrated?.cloudDestinations[_drive], {_email: _entry('drive-file')});
    });

    test('returns null when there is no Dropbox entry for this email', () {
      expect(DropboxLegacyDestinationMigrator.migrate(_asset({}), _user), isNull);
      expect(
        DropboxLegacyDestinationMigrator.migrate(
          _asset({
            _dropbox: {'other@example.com': _entry('id:other')},
          }),
          _user,
        ),
        isNull,
      );
      expect(
        DropboxLegacyDestinationMigrator.migrate(
          _asset({
            _drive: {_email: _entry('drive-file')},
          }),
          _user,
        ),
        isNull,
      );
    });

    test('running it again changes nothing', () {
      final once = DropboxLegacyDestinationMigrator.migrate(
        _asset({
          _dropbox: {_email: _entry('id:legacy')},
        }),
        _user,
      )!;

      expect(DropboxLegacyDestinationMigrator.migrate(once, _user), isNull);
    });
  });
}
