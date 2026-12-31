import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/charging_session.dart';
import '../services/charging_calculator.dart';
import '../state/app_controller.dart';

class ChargingScreen extends StatefulWidget {
  final AppController controller;

  const ChargingScreen({super.key, required this.controller});

  @override
  State<ChargingScreen> createState() => _ChargingScreenState();
}

class _ChargingScreenState extends State<ChargingScreen> {
  int _currentPercent = 25;
  int _targetPercent = 100;
  bool _includeTrickle = true;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.controller.activeSession != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatTimeWithDay(DateTime dt) {
    final now = DateTime.now();
    final timeStr = DateFormat('HH:mm').format(dt);
    final isToday = dt.year == now.year &&
        dt.month == now.month &&
        dt.day == now.day;
    final tomorrow = now.add(const Duration(days: 1));
    final isTomorrow = dt.year == tomorrow.year &&
        dt.month == tomorrow.month &&
        dt.day == tomorrow.day;

    if (isToday) return 'Hôm nay, $timeStr';
    if (isTomorrow) return 'Ngày mai, $timeStr';
    return '${DateFormat('dd/MM').format(dt)}, $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final session = widget.controller.activeSession;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final vndFormat = NumberFormat('#,##0', 'vi_VN');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Header chào chủ xe & tên xe
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.electric_moped_rounded,
                    color: colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Xin chào, ${settings.ownerName}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${settings.vehicleName} • ${ChargingCalculator.effectiveMinutesPerPercent(settings).toStringAsFixed(2)} phút / 1%',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Gợi ý sạc nhồi cân bằng pin nếu đã > 8 lần chưa sạc nhồi
        if (widget.controller.chargesSinceLastTrickle >= 8) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.battery_saver_rounded,
                    color: Colors.amber, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Đã ${widget.controller.chargesSinceLastTrickle} lần sạc chưa sạc nhồi. Nên sạc 100% + sạc nhồi để cân bằng cell pin!',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),

        if (session != null)
          _buildActiveSessionView(context, session, vndFormat)
        else
          _buildPlannerView(context, vndFormat),
      ],
    );
  }

  Widget _buildActiveSessionView(
    BuildContext context,
    ActiveChargingSession session,
    NumberFormat vndFormat,
  ) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();

    final elapsedSec = now.difference(session.startTime).inSeconds;
    final totalSec = session.totalDurationSeconds.clamp(1, 1000000);
    final remainingTotalSec = (totalSec - elapsedSec).clamp(0, totalSec);
    final remainingChargeSec =
        (session.chargeDurationSeconds - elapsedSec).clamp(0, session.chargeDurationSeconds);

    final isInTricklePhase =
        session.includeTrickle &&
        session.trickleDurationSeconds > 0 &&
        elapsedSec >= session.chargeDurationSeconds &&
        elapsedSec < totalSec;
    final isFullyDone = elapsedSec >= totalSec;

    final chargeProgress = session.chargeDurationSeconds > 0
        ? (elapsedSec / session.chargeDurationSeconds).clamp(0.0, 1.0)
        : 1.0;
    final estimatedLivePercent = (session.startPercent +
            (session.targetPercent - session.startPercent) * chargeProgress)
        .round()
        .clamp(session.startPercent, session.targetPercent);

    final totalProgress = (elapsedSec / totalSec).clamp(0.0, 1.0);

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: (isFullyDone
                            ? Colors.green
                            : isInTricklePhase
                                ? Colors.amber
                                : colorScheme.primary)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isFullyDone
                        ? '✅ ĐÃ SẠC XONG HOÀN TOÀN'
                        : isInTricklePhase
                            ? '🔋 ĐANG SẠC NHỒI CÂN BẰNG CELL'
                            : '⚡ ĐANG SẠC PIN',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isFullyDone
                          ? Colors.green
                          : isInTricklePhase
                              ? Colors.amber
                              : colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isFullyDone
                      ? '00:00:00'
                      : ChargingCalculator.formatCountdown(remainingTotalSec),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isFullyDone
                      ? 'Chủ xe ${settings.ownerName} có thể rút sạc'
                      : isInTricklePhase
                          ? 'Thời gian sạc nhồi còn lại'
                          : 'Tổng thời gian còn lại (mục tiêu ${session.targetPercent}%)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: totalProgress,
                    minHeight: 12,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pin ước tính: $estimatedLivePercent%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    Text(
                      '${(totalProgress * 100).toStringAsFixed(0)}% tiến độ',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const Divider(height: 28),
                _infoRow(
                  context,
                  'Bắt đầu lúc',
                  '${DateFormat('HH:mm').format(session.startTime)} (${session.startPercent}%)',
                ),
                if (session.includeTrickle && session.trickleDurationSeconds > 0)
                  _infoRow(
                    context,
                    'Đạt ${session.targetPercent}% lúc',
                    isInTricklePhase || isFullyDone
                        ? 'Đã đạt'
                        : '${_formatTimeWithDay(session.targetReachTime)} (còn ${ChargingCalculator.formatDurationMinutes(remainingChargeSec / 60)})',
                  ),
                _infoRow(
                  context,
                  session.includeTrickle && session.trickleDurationSeconds > 0
                      ? 'Xong hoàn toàn (cả sạc nhồi)'
                      : 'Dự kiến sạc xong',
                  _formatTimeWithDay(session.fullCompleteTime),
                  highlight: true,
                ),
                _infoRow(
                  context,
                  'Năng lượng dự kiến',
                  '${session.estimatedKwh.toStringAsFixed(2)} kWh (~${vndFormat.format((session.estimatedKwh * settings.electricityPriceVnd).round())} đ)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.controller.cancelActiveSession();
                },
                icon: const Icon(Icons.close_rounded),
                label: const Text('Hủy sạc'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: () => _showCompleteDialog(
                  context,
                  session,
                  estimatedLivePercent,
                  isFullyDone || isInTricklePhase,
                ),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Hoàn tất & Lưu'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showCompleteDialog(
    BuildContext context,
    ActiveChargingSession session,
    int suggestedPercent,
    bool defaultTrickleDone,
  ) async {
    int endPct = suggestedPercent;
    bool trickleDone = defaultTrickleDone && session.includeTrickle;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Hoàn tất phiên sạc'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pin thực tế lúc rút sạc: $endPct%'),
                  Slider(
                    value: endPct.toDouble(),
                    min: session.startPercent.toDouble(),
                    max: 100,
                    divisions: (100 - session.startPercent).clamp(1, 100),
                    label: '$endPct%',
                    onChanged: (v) =>
                        setDialogState(() => endPct = v.round()),
                  ),
                  if (session.includeTrickle)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Đã sạc nhồi cân bằng cell'),
                      value: trickleDone,
                      onChanged: (v) =>
                          setDialogState(() => trickleDone = v ?? false),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Đóng'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Lưu thống kê'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      await widget.controller.completeActiveSession(
        actualEndPercent: endPct,
        completedTrickle: trickleDone,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu phiên sạc vào thống kê!')),
        );
      }
    }
  }

  Widget _buildPlannerView(BuildContext context, NumberFormat vndFormat) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_targetPercent < _currentPercent) {
      _targetPercent = _currentPercent;
    }

    final estimate = ChargingCalculator.calculate(
      settings: settings,
      currentPercent: _currentPercent,
      targetPercent: _targetPercent,
      includeTrickle: _includeTrickle,
    );

    return Column(
      children: [
        // Card chọn % pin hiện tại & mục tiêu
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pin hiện tại',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          onPressed: _currentPercent > 0
                              ? () => setState(() => _currentPercent--)
                              : null,
                          icon: const Icon(Icons.remove, size: 18),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '$_currentPercent%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          onPressed: _currentPercent < 99
                              ? () => setState(() {
                                    _currentPercent++;
                                    if (_targetPercent < _currentPercent) {
                                      _targetPercent = _currentPercent;
                                    }
                                  })
                              : null,
                          icon: const Icon(Icons.add, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
                Slider(
                  value: _currentPercent.toDouble(),
                  min: 0,
                  max: 99,
                  divisions: 99,
                  label: '$_currentPercent%',
                  onChanged: (val) {
                    setState(() {
                      _currentPercent = val.round();
                      if (_targetPercent < _currentPercent) {
                        _targetPercent = _currentPercent;
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mục tiêu sạc',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [80, 90, 100].map((pct) {
                        final disabled = pct < _currentPercent;
                        return ChoiceChip(
                          label: Text('$pct%'),
                          selected: _targetPercent == pct,
                          onSelected: disabled
                              ? null
                              : (_) => setState(() => _targetPercent = pct),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                if (_targetPercent == 100 && settings.trickleChargeHours > 0) ...[
                  const Divider(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Bao gồm sạc nhồi cân bằng cell'),
                    subtitle: Text(
                      'Thêm ${settings.trickleChargeHours.toStringAsFixed(settings.trickleChargeHours % 1 == 0 ? 0 : 1)} giờ sau khi pin đạt 100%',
                    ),
                    value: _includeTrickle,
                    onChanged: (v) => setState(() => _includeTrickle = v),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Card kết quả dự kiến
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DỰ KIẾN THỜI GIAN SẠC',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        ChargingCalculator.formatDurationMinutes(
                            estimate.totalMinutes),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '+${estimate.percentToCharge}% pin',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (estimate.trickleMinutes > 0) ...[
                  _infoRow(
                    context,
                    'Sạc lên ${estimate.targetPercent}%',
                    '${ChargingCalculator.formatDurationMinutes(estimate.chargeMinutes)} (${_formatTimeWithDay(estimate.estimatedTargetTime)})',
                  ),
                  _infoRow(
                    context,
                    'Sạc nhồi cân bằng',
                    ChargingCalculator.formatDurationMinutes(
                        estimate.trickleMinutes),
                  ),
                ],
                _infoRow(
                  context,
                  'Dự kiến hoàn tất',
                  _formatTimeWithDay(estimate.estimatedFullCompleteTime),
                  highlight: true,
                ),
                const Divider(height: 20),
                _infoRow(
                  context,
                  'Điện năng tiêu thụ',
                  '${estimate.estimatedEnergyKwh.toStringAsFixed(2)} kWh',
                ),
                _infoRow(
                  context,
                  'Tiền điện ước tính',
                  '${vndFormat.format(estimate.estimatedCostVnd.round())} VNĐ',
                ),
                _infoRow(
                  context,
                  'Quãng đường ước tính',
                  '${estimate.currentRangeKm.round()} km → ${estimate.targetRangeKm.round()} km',
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: estimate.percentToCharge > 0 ||
                    estimate.trickleMinutes > 0
                ? () async {
                    await widget.controller.startCharging(
                      currentPercent: _currentPercent,
                      targetPercent: _targetPercent,
                      includeTrickle: _includeTrickle,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Đã bắt đầu sạc & đặt thông báo cho ${settings.ownerName}!',
                          ),
                        ),
                      );
                    }
                  }
                : null,
            icon: const Icon(Icons.bolt_rounded),
            label: const Text(
              'Bắt đầu sạc & Đặt thông báo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(
    BuildContext context,
    String label,
    String value, {
    bool highlight = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                color: highlight ? colorScheme.primary : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
