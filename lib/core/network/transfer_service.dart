import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:remote_shutdown_desktop/core/model/r_desk_host.dart';

enum TransferStatus {
  preparing,
  uploading,
  completed,
  canceled,
  error,
}

class TransferProgress {
  final TransferStatus status;
  final int totalFiles;
  final int completedFiles;
  final String currentFileName;
  final int bytesSent;
  final int totalBytes;
  final String? errorMessage;

  const TransferProgress({
    required this.status,
    required this.totalFiles,
    required this.completedFiles,
    required this.currentFileName,
    required this.bytesSent,
    required this.totalBytes,
    this.errorMessage,
  });

  double get fraction =>
      totalBytes > 0 ? (bytesSent / totalBytes).clamp(0.0, 1.0) : 0.0;
}

class TransferService {
  final HttpClient _client = HttpClient();

  String? _activeSessionId;
  RdeskHost? _activeHost;
  HttpClientRequest? _activeRequest;
  bool _canceled = false;

  Future<void> sendFiles({
    required RdeskHost host,
    required List<PlatformFile> files,
    required void Function(TransferProgress progress) onProgress,
  }) async {
    final transferPort = host.transferPort;
    if (transferPort == null) {
      throw StateError('Host does not advertise a transfer port');
    }
    if (files.isEmpty) return;

    _canceled = false;
    _activeHost = host;
    _activeSessionId = null;

    final totalBytes = files.fold<int>(0, (sum, f) => sum + f.size);
    var totalSent = 0;

    onProgress(TransferProgress(
      status: TransferStatus.preparing,
      totalFiles: files.length,
      completedFiles: 0,
      currentFileName: files.first.name,
      bytesSent: 0,
      totalBytes: totalBytes,
    ));

    try {
      final fileEntries = <String, Map<String, dynamic>>{};
      final fileById = <String, PlatformFile>{};

      for (var i = 0; i < files.length; i++) {
        final file = files[i];
        final id = 'file_$i';
        fileById[id] = file;
        fileEntries[id] = {
          'id': id,
          'fileName': file.name,
          'size': file.size,
        };
      }

      final prepareUri = Uri(
        scheme: 'http',
        host: host.address,
        port: transferPort,
        path: '/api/transfer/prepare-upload',
      );

      final prepareReq = await _client.postUrl(prepareUri);
      _activeRequest = prepareReq;
      prepareReq.headers.contentType = ContentType.json;
      prepareReq.write(jsonEncode({'files': fileEntries}));

      final prepareRes = await prepareReq.close();
      _activeRequest = null;

      final prepareBody = await utf8.decodeStream(prepareRes);
      if (prepareRes.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Prepare failed (${prepareRes.statusCode}): $prepareBody',
          uri: prepareUri,
        );
      }

      final parsed = jsonDecode(prepareBody) as Map<String, dynamic>;
      final sessionId = parsed['sessionId'] as String;
      final tokens = Map<String, String>.from(parsed['files'] as Map);
      _activeSessionId = sessionId;

      var completedFiles = 0;

      for (final entry in tokens.entries) {
        if (_canceled) {
          onProgress(TransferProgress(
            status: TransferStatus.canceled,
            totalFiles: files.length,
            completedFiles: completedFiles,
            currentFileName: '',
            bytesSent: totalSent,
            totalBytes: totalBytes,
          ));
          return;
        }

        final fileId = entry.key;
        final token = entry.value;
        final file = fileById[fileId];
        if (file == null) continue;

        final uploadUri = Uri(
          scheme: 'http',
          host: host.address,
          port: transferPort,
          path: '/api/transfer/upload',
          queryParameters: {
            'sessionId': sessionId,
            'fileId': fileId,
            'token': token,
          },
        );

        final uploadReq = await _client.postUrl(uploadUri);
        _activeRequest = uploadReq;
        uploadReq.headers.contentType = ContentType.binary;
        uploadReq.contentLength = file.size;

        final Stream<List<int>> byteStream;
        if (file.path != null) {
          byteStream = File(file.path!).openRead();
        } else if (file.bytes != null) {
          byteStream = Stream.value(file.bytes!);
        } else {
          throw StateError('No readable path or bytes for ${file.name}');
        }

        await uploadReq.addStream(
          byteStream.map((chunk) {
            totalSent += chunk.length;
            onProgress(TransferProgress(
              status: TransferStatus.uploading,
              totalFiles: files.length,
              completedFiles: completedFiles,
              currentFileName: file.name,
              bytesSent: totalSent,
              totalBytes: totalBytes,
            ));
            return chunk;
          }),
        );

        final uploadRes = await uploadReq.close();
        _activeRequest = null;
        await uploadRes.drain<void>();

        if (_canceled) {
          onProgress(TransferProgress(
            status: TransferStatus.canceled,
            totalFiles: files.length,
            completedFiles: completedFiles,
            currentFileName: file.name,
            bytesSent: totalSent,
            totalBytes: totalBytes,
          ));
          return;
        }

        if (uploadRes.statusCode != HttpStatus.ok) {
          throw HttpException(
            'Upload failed (${uploadRes.statusCode}) for ${file.name}',
            uri: uploadUri,
          );
        }

        completedFiles++;
      }

      onProgress(TransferProgress(
        status: TransferStatus.completed,
        totalFiles: files.length,
        completedFiles: completedFiles,
        currentFileName: '',
        bytesSent: totalBytes,
        totalBytes: totalBytes,
      ));
    } catch (e) {
      if (_canceled) {
        onProgress(TransferProgress(
          status: TransferStatus.canceled,
          totalFiles: files.length,
          completedFiles: 0,
          currentFileName: '',
          bytesSent: totalSent,
          totalBytes: totalBytes,
        ));
        return;
      }
      onProgress(TransferProgress(
        status: TransferStatus.error,
        totalFiles: files.length,
        completedFiles: 0,
        currentFileName: '',
        bytesSent: totalSent,
        totalBytes: totalBytes,
        errorMessage: e.toString(),
      ));
    } finally {
      _activeRequest = null;
    }
  }

  Future<void> cancel() async {
    _canceled = true;
    try {
      _activeRequest?.abort();
    } catch (_) {}
    _activeRequest = null;

    final sessionId = _activeSessionId;
    final host = _activeHost;
    final port = host?.transferPort;
    if (sessionId != null && host != null && port != null) {
      try {
        final uri = Uri(
          scheme: 'http',
          host: host.address,
          port: port,
          path: '/api/transfer/cancel',
          queryParameters: {'sessionId': sessionId},
        );
        final req = await _client.postUrl(uri);
        final res = await req.close();
        await res.drain<void>();
      } catch (_) {}
    }
  }

  void dispose() {
    _client.close(force: true);
  }
}
