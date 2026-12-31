import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/charging_calculator.dart';
import '../state/app_controller.dart';

class StatsScreen extends StatelessWidget {
  final AppController controller;

  const StatsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settings = controller.settings;
    final history = controller.history;
    final vndFormat = NumberFormat('#,##0', 'vi_VN');

    final totalCount = history.length;
    final totalKwh = controller.totalEnergyKwh;
    final totalCost = controller.totalCostVnd;
    final avgKwh = totalCount > 0 ? totalKwh / totalCount : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // KPI Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            _kpiCard(
              context,
              icon: Icons.ev_station_rounded,
              label: 'Tổng số lần sạc',
              value: '$totalCount lần',
              color: colorScheme.primary,
            ),
            _kpiCard(
              context,
              icon: Icons.bolt_rounded,
              label: 'Tổng năng lượng',
              value: '${totalKwh.toStringAsFixed(2)} kWh',
              color: Colors.amber,
            ),
            _kpiCard(
              context,
              icon: Icons.payments_outlined,
              label: 'Tiền điện ước tính',
              value: '${vndFormat.format(totalCost.round())} đ',
              color: Colors.green,
            ),
            _kpiCard(
              context,
              icon: Icons.analytics_outlined,
              label: 'Trung bình / lần',
              value: '${avgKwh.toStringAsFixed(2)} kWh',
              color: Colors.cyan,
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Hiệu chỉnh năng lượng & Ghi nhận thủ công
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tune_rounded,
                        color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Hiệu chỉnh năng lượng theo công tơ',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Pin: ${settings.batteryCapacityKwh.toStringAsFixed(1)} kWh • Hệ số hiệu chỉnh: ${settings.energyCalibrationFactor.toStringAsFixed(2)}x • Giá điện: ${vndFormat.format(settings.electricityPriceVnd.round())} đ/kWh',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showCalibrateDialog(context),
                        icon: const Icon(Icons.calculate_outlined, size: 18),
                        label: const Text('Hiệu chỉnh kWh'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _showAddManualDialog(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Thêm lần sạc'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'LỊCH SỬ CÁC LẦN SẠC',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
                letterSpacing: 0.8,
              ),
            ),
            if (history.isNotEmpty)
              TextButton(
                onPressed: () => _confirmClearHistory(context),
                child: const Text('Xóa tất cả'),
              ),
          ],
        ),

        if (history.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 44,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Chưa có lịch sử sạc nào',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hãy bắt đầu phiên sạc hoặc bấm "Thêm lần sạc" để ghi nhận.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...history.map((r) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.15),
                  child: Text(
                    '+${r.percentCharged}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                title: Text(
                  '${r.startPercent}% → ${r.endPercent}% (${r.energyKwh.toStringAsFixed(2)} kWh)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${DateFormat('dd/MM/yyyy HH:mm').format(r.startTime)} • ${ChargingCalculator.formatDurationMinutes(r.durationMinutes.toDouble())}'
                  '${r.trickleHours > 0 ? ' • Sạc nhồi ${r.trickleHours.toStringAsFixed(r.trickleHours % 1 == 0 ? 0 : 1)}h' : ''}\n'
                  'Chi phí: ${vndFormat.format(r.costVnd.round())} VNĐ',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => controller.deleteRecord(r.id),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _kpiCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCalibrateDialog(BuildContext context) async {
    final meterCtrl = TextEditingController();
    final pctCtrl = TextEditingController(text: '50');

    final result = await showDialog<double>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Hiệu chỉnh năng lượng'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Nhập số kWh thực tế đo được ở công tơ điện / ổ cắm thông minh và số % pin đã sạc được để app tự tính hệ số hiệu chỉnh chuẩn xác.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pctCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số % pin đã sạc (vd: 50)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: meterCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Số kWh đo ở công tơ (vd: 3.92)',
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
                final pct = int.tryParse(pctCtrl.text.trim()) ?? 0;
                final kwh = double.tryParse(
                        meterCtrl.text.trim().replaceAll(',', '.')) ??
                    0;
                if (pct > 0 && kwh > 0) {
                  final factor = ChargingCalculator.calibrateEnergyFactor(
                    measuredMeterKwh: kwh,
                    chargedPercent: pct,
                    batteryCapacityKwh: controller.settings.batteryCapacityKwh,
                  );
                  Navigator.pop(ctx, factor);
                }
              },
              child: const Text('Áp dụng'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await controller.updateSettings(
        controller.settings.copyWith(energyCalibrationFactor: result),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã cập nhật hệ số hiệu chỉnh: ${result.toStringAsFixed(2)}x',
            ),
          ),
        );
      }
    }
  }

  Future<void> _showAddManualDialog(BuildContext context) async {
    int startPct = 20;
    int endPct = 100;
    final durationCtrl = TextEditingController(text: '200');
    bool hadTrickle = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Thêm lần sạc thủ công'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pin lúc bắt đầu: $startPct%'),
                    Slider(
                      value: startPct.toDouble(),
                      min: 0,
                      max: 99,
                      divisions: 99,
                      onChanged: (v) => setDialogState(() {
                        startPct = v.round();
                        if (endPct < startPct) endPct = startPct;
                      }),
                    ),
                    Text('Pin lúc kết thúc: $endPct%'),
                    Slider(
                      value: endPct.toDouble(),
                      min: startPct.toDouble(),
                      max: 100,
                      divisions: (100 - startPct).clamp(1, 100),
                      onChanged: (v) =>
                          setDialogState(() => endPct = v.round()),
                    ),
                    TextField(
                      controller: durationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Tổng thời gian sạc (phút)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Có sạc nhồi'),
                      value: hadTrickle,
                      onChanged: (v) =>
                          setDialogState(() => hadTrickle = v ?? false),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final mins = int.tryParse(durationCtrl.text.trim()) ?? 60;
      await controller.addManualRecord(
        startPercent: startPct,
        endPercent: endPct,
        durationMinutes: mins.clamp(1, 10000),
        trickleHours:
            hadTrickle ? controller.settings.trickleChargeHours : 0.0,
      );
    }
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa toàn bộ lịch sử?'),
        content: const Text(
            'Hành động này sẽ xóa hết dữ liệu các lần sạc đã lưu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.clearHistory();
    }
  }
}
