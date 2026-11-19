import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/features/insights/completed_log_page.dart';
import 'package:anchor_app/features/insights/widgets/insights_kit.dart';
import 'package:anchor_app/widgets/anchor_skeleton.dart';

/// I02 Trends（node 2028:6194）。
///
/// 折线按周（4 周 / 13 周）或按月（全年 12 个月）聚合完成数，
/// 热力图统计周一到周五各三小时时段的完成密度，全部来自真实完成记录。
class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key, this.store});

  final InsightsStore? store;

  static const Key calendarKey = Key('insights_trends_calendar');
  static const Key retryKey = Key('insights_trends_retry');

  static Key periodKey(int index) => ValueKey<String>('insights_period_$index');

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  InsightsStore? _store;
  InsightsPeriod _period = InsightsPeriod.threeMonths;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final InsightsStore store = widget.store ?? InsightsScope.of(context);
    if (!identical(store, _store)) {
      _store = store;
      scheduleMicrotask(store.ensureTrends);
    }
  }

  List<String> _xLabels(AppStrings s, List<DateTime> starts) {
    switch (_period) {
      case InsightsPeriod.fourWeeks:
        return <String>[for (int i = 1; i <= 4; i++) s.insightsWeekShort(i)];
      case InsightsPeriod.threeMonths:
        final DateTime last = starts.isEmpty ? DateTime.now() : starts.last;
        return <String>[
          for (int i = 3; i >= 0; i--) s.monthShort(last.month - i),
        ];
      case InsightsPeriod.year:
        return <String>[for (int i = 1; i <= 4; i++) s.insightsQuarter(i)];
    }
  }

  void _openCompleted() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const CompletedLogPage()),
  );

  /// 折线只关心相对高度：最高的一周/月到顶，其余按比例。
  static List<double> _points(List<int> counts) {
    final int max = counts.fold<int>(0, (int a, int b) => a > b ? a : b);
    if (max <= 0) return List<double>.filled(counts.length, 0);
    return <double>[for (final int count in counts) count / max];
  }

  /// 四档热度：0 为底色，其余按当期最高值三等分。
  static List<List<int>> _levels(List<List<int>> heat) {
    int max = 0;
    for (final List<int> row in heat) {
      for (final int cell in row) {
        if (cell > max) max = cell;
      }
    }
    return <List<int>>[
      for (final List<int> row in heat)
        <int>[
          for (final int cell in row)
            cell <= 0 || max <= 0
                ? 0
                : ((cell * 3 + max - 1) ~/ max).clamp(1, 3),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InsightsStore? store = _store;
    if (store == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, Widget? _) {
        final InsightsTrendsData? trends = store.trends;
        if (trends == null) {
          return InsightsPageScaffold(
            title: s.insightsTrendsTitle,
            children: <Widget>[
              if (store.trendsFailed)
                SizedBox(
                  height: 240,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        s.insightsLoadFailed,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        key: TrendsPage.retryKey,
                        onPressed: store.refreshTrends,
                        child: Text(s.insightsRetry),
                      ),
                    ],
                  ),
                )
              else
                const SkeletonList(
                  rows: 3,
                  rowHeight: 88,
                  padding: EdgeInsets.only(top: 8),
                ),
            ],
          );
        }

        final InsightsTrendPeriodData data = trends.period(_period);
        final String change = data.changePct == 0
            ? s.insightsFlat
            : (data.changePct > 0
                  ? s.insightsUp(data.changePct)
                  : s.insightsDown(-data.changePct));

        return InsightsPageScaffold(
          title: s.insightsTrendsTitle,
          trailing: <Widget>[
            InsightsCircleButton(
              key: TrendsPage.calendarKey,
              icon: Icons.calendar_month_outlined,
              label: s.insightsCompletedTitle,
              onTap: _openCompleted,
            ),
          ],
          children: <Widget>[
            _PeriodSwitch(
              period: _period,
              strings: s,
              onPicked: (InsightsPeriod picked) =>
                  setState(() => _period = picked),
            ),
            const SizedBox(height: 14),
            _TrendCard(
              data: data,
              points: _points(data.counts),
              change: change,
              positive: data.changePct >= 0,
              strings: s,
              colors: c,
              xLabels: _xLabels(s, data.starts),
            ),
            const SizedBox(height: 14),
            _HeatmapCard(heat: _levels(data.heat), strings: s, colors: c),
          ],
        );
      },
    );
  }
}

class _PeriodSwitch extends StatelessWidget {
  const _PeriodSwitch({
    required this.period,
    required this.strings,
    required this.onPicked,
  });

  final InsightsPeriod period;
  final AppStrings strings;
  final ValueChanged<InsightsPeriod> onPicked;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < InsightsPeriod.values.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: _Segment(
                selected: InsightsPeriod.values[i] == period,
                label: strings.insightsPeriodLabel(
                  InsightsPeriod.values[i].name,
                ),
                onTap: () => onPicked(InsightsPeriod.values[i]),
                index: i,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.selected,
    required this.label,
    required this.onTap,
    required this.index,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: TrendsPage.periodKey(index),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : null,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                (selected
                        ? AppTextStyles.labelSmallSemiBold
                        : AppTextStyles.labelSmall)
                    .copyWith(
                      color: selected ? c.textOnPrimary : c.textSecondary,
                    ),
          ),
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.data,
    required this.points,
    required this.change,
    required this.positive,
    required this.strings,
    required this.colors,
    required this.xLabels,
  });

  final InsightsTrendPeriodData data;
  final List<double> points;
  final String change;
  final bool positive;
  final AppStrings strings;
  final AppSemanticColors colors;
  final List<String> xLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 50,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        strings.insightsTasksPerWeek,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            '${data.average}',
                            style: AppTextStyles.numberMedium.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                strings.insightsAvgWeek,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMediumMedium.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    change,
                    style: AppTextStyles.labelSmall.copyWith(
                      height: 18 / 12,
                      color: positive ? colors.textSuccess : colors.textDanger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
            child: CustomPaint(
              painter: _TrendLinePainter(
                points: points,
                line: colors.bgPrimary,
                area: colors.bgSubtle,
                dotFill: colors.bgSurface,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                for (final String label in xLabels)
                  Text(
                    label,
                    style: AppTextStyles.labelSmall.copyWith(
                      height: 18 / 12,
                      color: colors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 面积折线：浅色填充 + ink 描边 + 末端白心圆点（设计稿 12×12）。
class _TrendLinePainter extends CustomPainter {
  _TrendLinePainter({
    required this.points,
    required this.line,
    required this.area,
    required this.dotFill,
  });

  final List<double> points;
  final Color line;
  final Color area;
  final Color dotFill;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // 设计稿面积从统计区顶端 10px 开始，底边贴住 110 高的绘图区。
    const double topPad = 10;
    final double chartHeight = size.height - topPad;
    Offset at(int i) {
      final double x = points.length == 1
          ? size.width / 2
          : size.width * i / (points.length - 1);
      final double y = topPad + chartHeight * (1 - points[i]);
      return Offset(x, y);
    }

    final Path path = Path()..moveTo(at(0).dx, at(0).dy);
    for (int i = 1; i < points.length; i++) {
      final Offset prev = at(i - 1);
      final Offset current = at(i);
      final Offset mid = Offset(
        (prev.dx + current.dx) / 2,
        (prev.dy + current.dy) / 2,
      );
      path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
    }
    final Offset last = at(points.length - 1);
    path.lineTo(last.dx, last.dy);

    final Path fill = Path.from(path)
      ..lineTo(last.dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = area);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(last, 6, Paint()..color = dotFill);
    canvas.drawCircle(
      last,
      6,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TrendLinePainter old) =>
      old.points != points ||
      old.line != line ||
      old.area != area ||
      old.dotFill != dotFill;
}

/// 362×216：5 个工作日 × 8 个三小时时段，四档墨色。
class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({
    required this.heat,
    required this.strings,
    required this.colors,
  });

  final List<List<int>> heat;
  final AppStrings strings;
  final AppSemanticColors colors;

  Color _cell(int level) => switch (level) {
    1 => colors.bgMuted,
    2 => colors.chartMid,
    3 => colors.chartHigh,
    _ => colors.bgSubtle,
  };

  @override
  Widget build(BuildContext context) {
    final List<String> hours = strings.insightsHourLabels;
    return Container(
      height: 216,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.insightsWhen,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          for (int day = 0; day < heat.length; day++) ...<Widget>[
            if (day > 0) const SizedBox(height: 4),
            SizedBox(
              height: 22,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 34,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        strings.insightsWeekdayShort(day + 1),
                        maxLines: 1,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        for (int h = 0; h < heat[day].length; h++) ...<Widget>[
                          if (h > 0) const SizedBox(width: 2),
                          Expanded(
                            child: Container(
                              height: 22,
                              decoration: BoxDecoration(
                                color: _cell(heat[day][h]),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 18,
            child: Row(
              children: <Widget>[
                const SizedBox(width: 36),
                for (final String hour in hours)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          hour,
                          maxLines: 1,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: colors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
