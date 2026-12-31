import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../services/charging_calculator.dart';
import '../services/notification_service.dart';
import '../services/update_service.dart';
import '../state/app_controller.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;

  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _vehicleCtrl;
  late TextEditingController _ownerCtrl;
  late TextEditingController _min1Ctrl;
  late TextEditingController _min10Ctrl;
  late TextEditingController _trickleCtrl;
  late TextEditingController _capacityCtrl;
  late TextEditingController _calibCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _rangeCtrl;
  late TextEditingController _githubRepoCtrl;
  String _appVersion = '1.0.0';
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _syncControllers(widget.controller.settings);
    UpdateService.instance.getCurrentVersion().then((v) {
      if (mounted) setState(() => _appVersion = v);
    });
  }

  void _syncControllers(AppSettings s) {
    _vehicleCtrl = TextEditingController(text: s.vehicleName);
    _ownerCtrl = TextEditingController(text: s.ownerName);
    _min1Ctrl = TextEditingController(text: s.minutesPer1Percent.toString());
    _min10Ctrl = TextEditingController(text: s.minutesPer10Percent.toString());
    _trickleCtrl = TextEditingController(text: s.trickleChargeHours.toString());
    _capacityCtrl =
        TextEditingController(text: s.batteryCapacityKwh.toString());
    _calibCtrl =
        TextEditingController(text: s.energyCalibrationFactor.toStringAsFixed(2));
    _priceCtrl =
        TextEditingController(text: s.electricityPriceVnd.round().toString());
    _rangeCtrl = TextEditingController(text: s.rangeAt100Km.round().toString());
    _githubRepoCtrl = TextEditingController(text: s.githubRepo);
  }

  @override
  void dispose() {
    _vehicleCtrl.dispose();
    _ownerCtrl.dispose();
    _min1Ctrl.dispose();
    _min10Ctrl.dispose();
    _trickleCtrl.dispose();
    _capacityCtrl.dispose();
    _calibCtrl.dispose();
    _priceCtrl.dispose();
    _rangeCtrl.dispose();
    _githubRepoCtrl.dispose();
    super.dispose();
  }

  double _parseDouble(String text, double fallback) {
    return double.tryParse(text.trim().replaceAll(',', '.')) ?? fallback;
  }

  Future<void> _saveAll() async {
    final cur = widget.controller.settings;
    final updated = cur.copyWith(
      vehicleName: _vehicleCtrl.text.trim().isEmpty
          ? 'DatBike Quantum'
          : _vehicleCtrl.text.trim(),
      ownerName: _ownerCtrl.text.trim().isEmpty
          ? 'Huỳnh Tấn Bảo Huy'
          : _ownerCtrl.text.trim(),
      minutesPer1Percent:
          _parseDouble(_min1Ctrl.text, cur.minutesPer1Percent).clamp(0.1, 60.0),
      minutesPer10Percent:
          _parseDouble(_min10Ctrl.text, cur.minutesPer10Percent).clamp(1.0, 600.0),
      trickleChargeHours:
          _parseDouble(_trickleCtrl.text, cur.trickleChargeHours).clamp(0.0, 12.0),
      batteryCapacityKwh:
          _parseDouble(_capacityCtrl.text, cur.batteryCapacityKwh).clamp(1.0, 50.0),
      energyCalibrationFactor:
          _parseDouble(_calibCtrl.text, cur.energyCalibrationFactor).clamp(0.5, 2.5),
      electricityPriceVnd:
          _parseDouble(_priceCtrl.text, cur.electricityPriceVnd).clamp(0.0, 20000.0),
      rangeAt100Km:
          _parseDouble(_rangeCtrl.text, cur.rangeAt100Km).clamp(10.0, 1000.0),
      githubRepo: _githubRepoCtrl.text.trim().isEmpty
          ? cur.githubRepo
          : _githubRepoCtrl.text.trim(),
    );
    await widget.controller.updateSettings(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu cài đặt!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // 1. Thông tin xe & chủ xe
        _sectionHeader(context, 'THÔNG TIN XE & CHỦ XE'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  controller: _vehicleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên xe',
                    prefixIcon: Icon(Icons.electric_moped_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ownerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ xe (hiển thị trong thông báo)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // 2. Thời gian sạc thực tế 1% & 10%
        _sectionHeader(context, 'TỐC ĐỘ SẠC THỰC TẾ'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _min1Ctrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: '1% mất (phút)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _min10Ctrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: '10% mất (phút)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Ưu tiên tính toán theo:'),
                const SizedBox(height: 6),
                SegmentedButton<SpeedCalculationMode>(
                  segments: const [
                    ButtonSegment(
                      value: SpeedCalculationMode.tenPercent,
                      label: Text('Mốc 10%'),
                    ),
                    ButtonSegment(
                      value: SpeedCalculationMode.onePercent,
                      label: Text('Mốc 1%'),
                    ),
                    ButtonSegment(
                      value: SpeedCalculationMode.average,
                      label: Text('Trung bình'),
                    ),
                  ],
                  selected: {settings.speedMode},
                  onSelectionChanged: (sel) {
                    widget.controller.updateSettings(
                      settings.copyWith(speedMode: sel.first),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tốc độ áp dụng: ${ChargingCalculator.effectiveMinutesPerPercent(settings).toStringAsFixed(2)} phút/1%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _showSpeedCalibratorDialog(context),
                      icon: const Icon(Icons.timer_outlined, size: 18),
                      label: const Text('Đo thực tế'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // 3. Sạc nhồi
        _sectionHeader(context, 'SẠC NHỒI CÂN BẰNG CELL'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [0.0, 0.5, 1.0, 1.5, 2.0].map((hrs) {
                    final label = hrs == 0
                        ? 'Tắt'
                        : '${hrs.toStringAsFixed(hrs % 1 == 0 ? 0 : 1)} tiếng';
                    return ChoiceChip(
                      label: Text(label),
                      selected:
                          (settings.trickleChargeHours - hrs).abs() < 0.01,
                      onSelected: (_) {
                        _trickleCtrl.text = hrs.toString();
                        widget.controller.updateSettings(
                          settings.copyWith(trickleChargeHours: hrs),
                        );
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _trickleCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Số tiếng sạc nhồi tùy chỉnh (giờ)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // 4. Cài đặt thông báo
        _sectionHeader(context, 'CÀI ĐẶT THÔNG BÁO'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Thông báo trước khi đầy (phút):'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [60, 45, 30, 15, 10, 5].map((mins) {
                    final selected = settings.preNotifyMinutes.contains(mins);
                    return FilterChip(
                      label: Text('Trước $mins phút'),
                      selected: selected,
                      onSelected: (val) {
                        final next = List<int>.from(settings.preNotifyMinutes);
                        if (val) {
                          if (!next.contains(mins)) next.add(mins);
                        } else {
                          next.remove(mins);
                        }
                        next.sort((a, b) => b.compareTo(a));
                        widget.controller.updateSettings(
                          settings.copyWith(preNotifyMinutes: next),
                        );
                      },
                    );
                  }).toList(),
                ),
                const Divider(height: 22),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Thông báo khi đạt 100% (trước sạc nhồi)'),
                  value: settings.notifyAt100BeforeTrickle,
                  onChanged: (v) => widget.controller.updateSettings(
                    settings.copyWith(notifyAt100BeforeTrickle: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Thông báo đã sạc xong hoàn toàn'),
                  subtitle: const Text('Bao gồm cả thời gian sạc nhồi (nếu có)'),
                  value: settings.notifyOnFullComplete,
                  onChanged: (v) => widget.controller.updateSettings(
                    settings.copyWith(notifyOnFullComplete: v),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await NotificationService.instance
                          .showTestNotification(widget.controller.settings);
                    },
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Gửi thông báo thử nghiệm'),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // 5. Thông số pin & Hiệu chỉnh năng lượng
        _sectionHeader(context, 'THÔNG SỐ PIN & HIỆU CHỈNH NĂNG LƯỢNG'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _capacityCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Dung lượng pin (kWh)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _calibCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Hệ số hiệu chỉnh',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá điện (VNĐ/kWh)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _rangeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quãng đường 100% (km)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Giao diện
        Card(
          child: SwitchListTile(
            title: const Text('Giao diện tối (Dark Mode)'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: settings.darkMode,
            onChanged: (v) => widget.controller.updateSettings(
              settings.copyWith(darkMode: v),
            ),
          ),
        ),

        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: _saveAll,
          icon: const Icon(Icons.save_rounded),
          label: const Text(
            'Lưu tất cả cài đặt',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),

        const SizedBox(height: 22),

        // 6. Cập nhật từ xa qua GitHub Releases
        _sectionHeader(context, 'CẬP NHẬT TỪ XA (GITHUB RELEASES)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _githubRepoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'GitHub Repo (username/ten-repo)',
                    prefixIcon: Icon(Icons.code_rounded),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Phiên bản hiện tại: v$_appVersion',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed:
                          _checkingUpdate ? null : () => _checkUpdate(context),
                      icon: _checkingUpdate
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.system_update_rounded, size: 18),
                      label: Text(_checkingUpdate
                          ? 'Đang kiểm tra...'
                          : 'Kiểm tra cập nhật'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

        // 7. Thông tin bản quyền
        Card(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.verified_user_outlined,
                    color: colorScheme.primary, size: 28),
                const SizedBox(height: 8),
                Text(
                  'Quantum Charge — DatBike Quantum',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bản quyền © Huỳnh Tấn Bảo Huy',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Email: baohuy0988@gmail.com',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
      ),
    );
  }

  Future<void> _showSpeedCalibratorDialog(BuildContext context) async {
    final startCtrl = TextEditingController(text: '20');
    final endCtrl = TextEditingController(text: '40');
    final minsCtrl = TextEditingController(text: '50');

    final res = await showDialog<({double per1Pct, double per10Pct})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đo tốc độ sạc thực tế'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Nhập % pin lúc bắt đầu, % pin lúc kết thúc đo và tổng số phút đã sạc để app tự tính thời gian 1% và 10%.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: startCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '% pin đầu',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: endCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '% pin sau',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minsCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Thời gian đã sạc (phút)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final s = int.tryParse(startCtrl.text.trim()) ?? 0;
              final e = int.tryParse(endCtrl.text.trim()) ?? 0;
              final m =
                  double.tryParse(minsCtrl.text.trim().replaceAll(',', '.')) ??
                      0;
              if (e > s && m > 0) {
                Navigator.pop(
                  ctx,
                  ChargingCalculator.calibrateSpeed(
                    startPercent: s,
                    endPercent: e,
                    elapsedMinutes: m,
                  ),
                );
              }
            },
            child: const Text('Áp dụng'),
          ),
        ],
      ),
    );

    if (res != null) {
      _min1Ctrl.text = res.per1Pct.toStringAsFixed(2);
      _min10Ctrl.text = res.per10Pct.toStringAsFixed(1);
      await _saveAll();
    }
  }

  Future<void> _checkUpdate(BuildContext context) async {
    final repo = _githubRepoCtrl.text.trim();
    if (repo.isNotEmpty && repo != widget.controller.settings.githubRepo) {
      await widget.controller.updateSettings(
        widget.controller.settings.copyWith(githubRepo: repo),
      );
    }

    setState(() => _checkingUpdate = true);
    final res = await UpdateService.instance.checkForUpdate(repo);
    if (!context.mounted) return;
    setState(() => _checkingUpdate = false);

    if (res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
      return;
    }

    if (!res.hasUpdate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bạn đang dùng phiên bản mới nhất (v${res.currentVersion}).',
          ),
        ),
      );
      return;
    }

    final sizeMb = res.apkSizeBytes != null
        ? '${(res.apkSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB'
        : 'Không rõ dung lượng';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool downloading = false;
        double progress = 0.0;
        String? error;

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Có bản cập nhật mới (${res.latestVersion})'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Phiên bản hiện tại: v${res.currentVersion}'),
                    Text('Dung lượng file APK: $sizeMb'),
                    if (res.releaseNotes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Nội dung cập nhật:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(res.releaseNotes),
                    ],
                    if (downloading) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: 6),
                      Text('Đang tải: ${(progress * 100).toStringAsFixed(0)}%'),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(
                            color: Theme.of(ctx).colorScheme.error),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (!downloading)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Để sau'),
                  ),
                FilledButton.icon(
                  onPressed: downloading || res.apkDownloadUrl == null
                      ? null
                      : () async {
                          setDialogState(() {
                            downloading = true;
                            error = null;
                          });
                          final err =
                              await UpdateService.instance.downloadAndInstallApk(
                            url: res.apkDownloadUrl!,
                            onProgress: (p) {
                              if (ctx.mounted) {
                                setDialogState(() => progress = p);
                              }
                            },
                          );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setDialogState(() {
                              downloading = false;
                              error = err;
                            });
                          } else {
                            Navigator.pop(ctx);
                          }
                        },
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    res.apkDownloadUrl == null
                        ? 'Thiếu file .apk'
                        : 'Tải & Cài đặt',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
