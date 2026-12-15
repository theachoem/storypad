import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/databases/models/asset_db_model.dart';
import 'package:storypad/core/objects/dropbox_user_object.dart';
import 'package:storypad/core/services/backups/backup_service_type.dart';
import 'package:storypad/core/types/asset_type.dart';

DropboxUserObject _user({required String id, String email = 'thea@example.com'}) {
  return DropboxUserObject(
    id: id,
    email: email,
    displayName: 'Thea',
    photoUrl: null,
    accessToken: 'access',
    refreshToken: 'refresh',
    accessTokenExpiresAt: DateTime(2027, 1, 1),
    autoBackupEnabled: true,
  );
}

void main() {
  group('DropboxUserObject', () {
    final user = _user(id: 'dbid:AAA');

    test('round-trips through JSON', () {
      final decoded = DropboxUserObject.fromJson(user.toJson());

      expect(decoded.id, user.id);
      expect(decoded.email, user.email);
      expect(decoded.destinationKey, user.destinationKey);
    });

    test('identifier is the email, for display only', () {
      expect(user.identifier, 'thea@example.com');
    });

    test('destinationKey is the account_id, never the email', () {
      expect(user.destinationKey, 'dbid:AAA');
    });

    test('globalId is scoped by serviceType and account_id', () {
      expect(user.globalId, 'dropbox_dbid:AAA');
    });

    // Dropbox lets several accounts (workspaces) share one email: each must
    // see only the media uploaded to it.
    test('two accounts sharing an email never share an asset destination', () {
      final workspaceA = _user(id: 'dbid:AAA');
      final workspaceB = _user(id: 'dbid:BBB');
      final now = DateTime(2026, 1, 1);
      final asset = AssetDbModel(
        id: 1,
        originalSource: 'images/1.jpg',
        cloudDestinations: {
          BackupServiceType.dropbox.id: {
            workspaceA.destinationKey: {'file_id': 'id:on-a', 'file_name': '1.jpg'},
          },
        },
        createdAt: now,
        updatedAt: now,
        lastSavedDeviceId: null,
        permanentlyDeletedAt: null,
        type: AssetType.image,
        tags: null,
      );

      expect(workspaceA.destinationKey, isNot(workspaceB.destinationKey));
      expect(
        asset.cloudFileIdFor(serviceType: BackupServiceType.dropbox, identifier: workspaceA.destinationKey),
        'id:on-a',
      );
      expect(
        asset.cloudFileIdFor(serviceType: BackupServiceType.dropbox, identifier: workspaceB.destinationKey),
        isNull,
      );
    });
  });
}
