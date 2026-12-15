part of '../paywall_view.dart';

class _PurchaseSyncAvatarButton extends StatelessWidget {
  const _PurchaseSyncAvatarButton();

  @override
  Widget build(BuildContext context) {
    final iapProvider = Provider.of<InAppPurchaseProvider>(context);
    final backupProvider = Provider.of<BackupProvider>(context);

    final services = backupProvider.services;
    final selectedService = services
        .where((s) => s.serviceType == iapProvider.selectedSyncProvider && s.isSignedIn)
        .firstOrNull;
    final photoUrl = selectedService?.currentUser?.photoUrl;

    final Widget avatar = GestureDetector(
      onTap: () => const SpPurchaseSyncProviderSheet().show(context: context),
      child: CircleAvatar(
        radius: 16,
        backgroundImage: photoUrl != null ? CachedNetworkImageProvider(photoUrl) : null,
        onBackgroundImageError: photoUrl != null ? (_, _) {} : null,
        child: photoUrl == null ? const Icon(SpIcons.cloudOff, size: 20) : null,
      ),
    );

    // In the side rail (iPhone Duo), centered on its line in a tap target as big as a button's, with no bar edge to
    // keep from.
    if (SpRailControls.isInRail(context)) {
      return SizedBox.square(
        dimension: kMinInteractiveDimension,
        child: Center(child: avatar),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(right: 16.0),
      child: avatar,
    );
  }
}
