import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class UpdateCheckResult {
  final bool hasUpdate;
  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final String? errorMessage;

  const UpdateCheckResult({
    required this.hasUpdate,
    required this.currentVersion,
    required this.latestVersion,
    this.releaseNotes = '',
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.errorMessage,
  });
}

class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// So sánh 2 chuỗi version dạng `1.0.2` hoặc `v1.0.2+3`.
  /// Trả về true nếu [latest] > [current].
  static bool isNewerVersion(String latest, String current) {
    List<int> parseParts(String v) {
      final cleaned = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;
      return cleaned
          .split('.')
          .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final l = parseParts(latest);
    final c = parseParts(current);
    final maxLen = l.length > c.length ? l.length : c.length;
    for (int i = 0; i < maxLen; i++) {
      final lv = i < l.length ? l[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (lv > cv) return true;
      if (lv < cv) return false;
    }
    return false;
  }

  Future<UpdateCheckResult> checkForUpdate(String githubRepo) async {
    final currentVersion = await getCurrentVersion();
    final repo = githubRepo.trim();

    if (!repo.contains('/') || repo.split('/').length != 2) {
      return UpdateCheckResult(
        hasUpdate: false,
        currentVersion: currentVersion,
        latestVersion: currentVersion,
        errorMessage:
            'Định dạng GitHub repo không hợp lệ (cần dạng username/ten-repo).',
      );
    }

    final uri =
        Uri.parse('https://api.github.com/repos/$repo/releases/latest');

    try {
      final resp = await http.get(
        uri,
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'QuantumChargeApp',
        },
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode == 404) {
        return UpdateCheckResult(
          hasUpdate: false,
          currentVersion: currentVersion,
          latestVersion: currentVersion,
          errorMessage:
              'Không tìm thấy Release nào trên repo "$repo". Hãy tạo Release và đính kèm file .apk trên GitHub.',
        );
      }

      if (resp.statusCode != 200) {
        return UpdateCheckResult(
          hasUpdate: false,
          currentVersion: currentVersion,
          latestVersion: currentVersion,
          errorMessage: 'Lỗi kết nối GitHub (HTTP ${resp.statusCode}).',
        );
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String? ?? '').trim();
      final body = (data['body'] as String? ?? '').trim();
      final assets = (data['assets'] as List<dynamic>? ?? []);

      String? apkUrl;
      int? apkSize;
      for (final asset in assets) {
        final map = asset as Map<String, dynamic>;
        final name = (map['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = map['browser_download_url'] as String?;
          apkSize = (map['size'] as num?)?.toInt();
          break;
        }
      }

      final newer = isNewerVersion(tagName, currentVersion);
      return UpdateCheckResult(
        hasUpdate: newer,
        currentVersion: currentVersion,
        latestVersion: tagName.isEmpty ? currentVersion : tagName,
        releaseNotes: body,
        apkDownloadUrl: apkUrl,
        apkSizeBytes: apkSize,
      );
    } catch (e) {
      return UpdateCheckResult(
        hasUpdate: false,
        currentVersion: currentVersion,
        latestVersion: currentVersion,
        errorMessage: 'Không thể kết nối mạng hoặc GitHub: $e',
      );
    }
  }

  Future<String?> downloadAndInstallApk({
    required String url,
    required void Function(double progress) onProgress,
  }) async {
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(url));
      final streamed = await client.send(req);
      if (streamed.statusCode != 200) {
        return 'Tải file thất bại (HTTP ${streamed.statusCode}).';
      }

      final contentLength = streamed.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/quantum_charge_update.apk');
      if (await file.exists()) {
        await file.delete();
      }

      final sink = file.openWrite();
      int received = 0;
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (contentLength > 0) {
          onProgress((received / contentLength).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      final openResult = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (openResult.type != ResultType.done) {
        return 'Không thể mở trình cài đặt: ${openResult.message}';
      }
      return null;
    } catch (e) {
      return 'Lỗi khi tải bản cập nhật: $e';
    } finally {
      client.close();
    }
  }
}
