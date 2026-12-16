import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../utils/app_motion.dart';
import '../utils/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import 'tactile_card.dart';

/// Pilihan tujuan akhir file ekspor/cadangan.
enum ExportDestination {
  saveToDevice,
  share,
}

/// Modal Bottom Sheet ringkas bergaya *Tactile Financial Ledger* agar pengguna
/// dapat memilih antara **Simpan ke Perangkat** atau **Bagikan ke Aplikasi Lain**.
class ExportDestinationSheet extends StatelessWidget {
  const ExportDestinationSheet({
    required this.title,
    super.key,
  });

  final String title;

  static Future<ExportDestination?> show(
    BuildContext context, {
    required String title,
  }) {
    return AppMotion.showSmoothBottomSheet<ExportDestination>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ExportDestinationSheet(title: title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.exportDestinationTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TactileCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  ListTile(
                    key: const Key('export_destination_save_tile'),
                    leading: Icon(
                      LucideIcons.download,
                      size: 20,
                      color: AppColors.accent(context),
                    ),
                    title: Text(
                      l10n.saveToDeviceBtn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.saveToDeviceSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () => Navigator.of(context)
                        .pop(ExportDestination.saveToDevice),
                  ),
                  const Divider(),
                  ListTile(
                    key: const Key('export_destination_share_tile'),
                    leading: Icon(
                      LucideIcons.share2,
                      size: 20,
                      color: AppColors.mutation(context),
                    ),
                    title: Text(
                      l10n.shareFileBtn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      l10n.shareFileSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 16),
                    onTap: () =>
                        Navigator.of(context).pop(ExportDestination.share),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
