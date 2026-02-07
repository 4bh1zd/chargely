import 'package:flutter/material.dart';
import 'battery_stream.dart';
import 'battery_estimator.dart';
import 'dart:math' as math;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      themeMode: ThemeMode.system,
      home: const BatteryScreen(),
    );
  }
}

class BatteryScreen extends StatefulWidget {
  const BatteryScreen({super.key});

  @override
  State<BatteryScreen> createState() => _BatteryScreenState();
}

class _BatteryScreenState extends State<BatteryScreen> {
  final estimator = BatteryEstimator();
  String? lastStatus;

  Color _getBatteryColor(int level, String status) {
    switch (status.toLowerCase()) {
      case 'charging':
        return Colors.green;
      case 'discharging':
        return Colors.amber;
      case 'full':
        return Colors.blue;
      case 'not charging':
        return Colors.orange;
      default:
        if (level > 60) return Colors.green;
        if (level > 20) return Colors.orange;
        return Colors.red;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'charging':
        return Icons.bolt;
      case 'discharging':
        return Icons.battery_std;
      case 'full':
        return Icons.battery_full;
      case 'not charging':
        return Icons.power_off;
      default:
        return Icons.battery_unknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: StreamBuilder<Map<String, dynamic>>(
        stream: BatteryStream.stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Initializing ChargeGuard...",
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data!;
          final level = data['level'];
          final status = data['status'];
          final source = data['source'];
          final health = data['health'];
          final timestamp = data['timestamp'];
          final chargeCounter = data['chargeCounter'];
          final temperature = data['temperature'];

          if (status != lastStatus) {
            estimator.reset();
            lastStatus = status;
          }

          estimator.tryEstimateCapacity(
            chargeCounterMicroAh: chargeCounter,
            level: level,
          );

          final rate = estimator.addSample(
            level: level,
            timestamp: timestamp,
          );

          final batteryColor = _getBatteryColor(level, status);

          return CustomScrollView(
            slivers: [
              SliverAppBar.large(
                expandedHeight: 120,
                pinned: true,
                backgroundColor: theme.colorScheme.surface,
                surfaceTintColor: theme.colorScheme.surfaceTint,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    'ChargeGuard',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  centerTitle: false,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Main Battery Card
                    _BatteryLevelCard(
                      level: level,
                      status: status,
                      batteryColor: batteryColor,
                      statusIcon: _getStatusIcon(status),
                      theme: theme,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Charging Rate Card
                    _ChargingRateCard(
                      rate: rate,
                      status: status,
                      theme: theme,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Battery Details Grid
                    Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.power,
                                label: 'Source',
                                value: source,
                                theme: theme,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.favorite,
                                label: 'Health',
                                value: health,
                                theme: theme,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          icon: Icons.thermostat,
                          label: 'Temperature',
                          value: '${temperature.toStringAsFixed(1)}°C',
                          theme: theme,
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Capacity Card
                    _CapacityCard(
                      capacityMah: estimator.capacityMah,
                      estimatedCapacityMah: estimator.estimatedCapacityMah,
                      theme: theme,
                    ),
                    
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BatteryLevelCard extends StatelessWidget {
  final int level;
  final String status;
  final Color batteryColor;
  final IconData statusIcon;
  final ThemeData theme;

  const _BatteryLevelCard({
    required this.level,
    required this.status,
    required this.batteryColor,
    required this.statusIcon,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            batteryColor.withOpacity(0.1),
            batteryColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: batteryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: batteryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      statusIcon,
                      size: 16,
                      color: batteryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: batteryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          CustomPaint(
            size: const Size(180, 180),
            painter: _BatteryCirclePainter(
              level: level,
              color: batteryColor,
            ),
            child: SizedBox(
              width: 180,
              height: 180,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$level%',
                      style: TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: batteryColor,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Battery Level',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BatteryCirclePainter extends CustomPainter {
  final int level;
  final Color color;

  _BatteryCirclePainter({required this.level, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    
    // Background circle
    final bgPaint = Paint()
      ..color = color.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    
    canvas.drawCircle(center, radius - 6, bgPaint);
    
    // Progress arc
    final progressPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          color,
          color.withOpacity(0.6),
        ],
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + (2 * math.pi * level / 100),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 6),
      -math.pi / 2,
      2 * math.pi * level / 100,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_BatteryCirclePainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.color != color;
  }
}

class _ChargingRateCard extends StatelessWidget {
  final int? rate;
  final String status;
  final ThemeData theme;

  const _ChargingRateCard({
    required this.rate,
    required this.status,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    String rateText;
    IconData icon;
    Color accentColor;

    if (rate == null) {
      rateText = "Calculating...";
      icon = Icons.hourglass_empty;
      accentColor = theme.colorScheme.primary;
    } else if (rate! > 0) {
      rateText = "+${rate} mA";
      icon = Icons.trending_up;
      accentColor = Colors.green;
    } else {
      rateText = "${rate!.abs()} mA";
      icon = Icons.trending_down;
      accentColor = Colors.amber;
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: accentColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Charging Rate',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rateText,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
          if (rate != null)
            Chip(
              label: Text(
                rate! > 0 ? 'Charging' : 'Draining',
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: accentColor.withOpacity(0.1),
              labelStyle: TextStyle(color: accentColor),
              side: BorderSide.none,
            ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final ThemeData theme;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: theme.colorScheme.primary,
            size: 24,
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CapacityCard extends StatelessWidget {
  final int capacityMah;
  final int? estimatedCapacityMah;
  final ThemeData theme;

  const _CapacityCard({
    required this.capacityMah,
    required this.estimatedCapacityMah,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.battery_charging_full,
              color: theme.colorScheme.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Battery Capacity',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$capacityMah mAh',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (estimatedCapacityMah != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Estimated',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}