import 'package:flutter/material.dart';
import 'package:remote_shutdown_desktop/core/network/transfer_service.dart';
import 'package:remote_shutdown_desktop/core/theme/app_colors.dart';

class TransferProgressDialog extends StatelessWidget {
  final ValueNotifier<TransferProgress> progressNotifier;
  final VoidCallback onCancel;

  const TransferProgressDialog({
    super.key,
    required this.progressNotifier,
    required this.onCancel,
  });

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TransferProgress>(
      valueListenable: progressNotifier,
      builder: (context, progress, _) {
        final isFinished = progress.status == TransferStatus.completed ||
            progress.status == TransferStatus.canceled ||
            progress.status == TransferStatus.error;

        final String title;
        switch (progress.status) {
          case TransferStatus.preparing:
            title = 'Preparing transfer...';
          case TransferStatus.uploading:
            title =
                'Sending (${progress.completedFiles + 1}/${progress.totalFiles})';
          case TransferStatus.completed:
            title = 'Transfer complete';
          case TransferStatus.canceled:
            title = 'Transfer canceled';
          case TransferStatus.error:
            title = 'Transfer failed';
        }

        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (progress.currentFileName.isNotEmpty) ...[
                Text(
                  progress.currentFileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
              ],
              LinearProgressIndicator(
                value: progress.status == TransferStatus.preparing
                    ? null
                    : progress.fraction,
                color: progress.status == TransferStatus.error
                    ? AppColors.danger
                    : AppColors.success,
              ),
              const SizedBox(height: 8),
              Text(
                '${_formatBytes(progress.bytesSent)} / ${_formatBytes(progress.totalBytes)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (progress.errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  progress.errorMessage!,
                  style: const TextStyle(fontSize: 12, color: AppColors.danger),
                ),
              ],
            ],
          ),
          actions: [
            if (!isFinished)
              TextButton(
                onPressed: onCancel,
                child: const Text('Cancel'),
              )
            else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
          ],
        );
      },
    );
  }
}
