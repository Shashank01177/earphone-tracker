import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;
import '../../shared/theme.dart';
import '../../core/services/session_service.dart';
import '../../core/database/app_database.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with TickerProviderStateMixin {
  late AnimationController _pulse;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _load();
  }

  Future<void> _load() async {
    final s = await ref.read(appDatabaseProvider).getTodayStats();
    if (mounted) setState(() => _stats = s);
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionServiceProvider);
    ref.listen(sessionServiceProvider, (_, __) => _load());
    final totalMin = (_stats['total_minutes'] as double? ?? 0) + (session.isConnected ? session.elapsedSeconds / 60 : 0);
    final vol = session.currentVolume;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Row(children: [
              const Icon(Icons.headphones, color: AppColors.accent, size: 28),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Earphone Tracker', style: Theme.of(context).textTheme.titleLarge),
                Text(_fmtDate(), style: const TextStyle(color: AppColors.subtext, fontSize: 12)),
              ]),
            ]),
            const SizedBox(height: 20),
            // Ring + Gauge
            Row(children: [
              Expanded(child: _Ring(totalMin: totalMin)),
              const SizedBox(width: 12),
              Expanded(child: _Gauge(vol: vol, connected: session.isConnected)),
            ]),
            const SizedBox(height: 14),
            // Session card
            _SessionCard(session: session, pulse: _pulse),
            const SizedBox(height: 14),
            // Stats
            Row(children: [
              _stat('${_stats['session_count'] ?? 0}', 'Sessions', AppColors.accent),
              const SizedBox(width: 8),
              _stat('${(_stats['avg_volume'] as double? ?? 0).toStringAsFixed(0)}%', 'Avg Vol', AppColors.safe),
              const SizedBox(width: 8),
              _stat('${(_stats['peak_volume'] as double? ?? 0).toStringAsFixed(0)}%', 'Peak Vol', AppColors.warn),
            ]),
            const SizedBox(height: 14),
            // Safety banner
            _SafetyBanner(vol: vol, connected: session.isConnected),
          ]),
        ),
      ),
    );
  }

  Widget _stat(String val, String label, Color c) => Expanded(
    child: Container(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [
        Text(val, style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: AppColors.subtext, fontSize: 10)),
      ]),
    ),
  );

  String _fmtDate() {
    final d = DateTime.now();
    const days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${days[d.weekday-1]}, ${d.day} ${months[d.month-1]} ${d.year}';
  }
}

class _Ring extends StatelessWidget {
  final double totalMin;
  const _Ring({required this.totalMin});
  @override
  Widget build(BuildContext context) {
    final frac = (totalMin / 480).clamp(0.0, 1.0);
    final h = totalMin ~/ 60; final m = (totalMin % 60).toInt();
    return Container(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const Text("Today's Usage", style: TextStyle(color: AppColors.subtext, fontSize: 12)),
        const SizedBox(height: 10),
        SizedBox(width: 120, height: 120, child: CustomPaint(
          painter: _RingP(frac, frac > 0.9 ? AppColors.danger : AppColors.accent),
          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${h}h ${m}m', style: const TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.bold)),
            const Text('of 8h', style: TextStyle(color: AppColors.subtext, fontSize: 11)),
          ])),
        )),
      ]),
    );
  }
}

class _RingP extends CustomPainter {
  final double f; final Color c;
  _RingP(this.f, this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width/2, size.height/2);
    final r = (size.width-16)/2;
    canvas.drawCircle(center, r, Paint()..color=AppColors.divider..style=PaintingStyle.stroke..strokeWidth=10..strokeCap=StrokeCap.round);
    if (f > 0) canvas.drawArc(Rect.fromCircle(center:center,radius:r),-math.pi/2,f*2*math.pi,false,Paint()..color=c..style=PaintingStyle.stroke..strokeWidth=10..strokeCap=StrokeCap.round);
  }
  @override bool shouldRepaint(_RingP o) => o.f != f;
}

class _Gauge extends StatelessWidget {
  final double vol; final bool connected;
  const _Gauge({required this.vol, required this.connected});
  @override
  Widget build(BuildContext context) {
    final c = connected ? volumeColor(vol) : AppColors.divider;
    return Container(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const Text('Current Volume', style: TextStyle(color: AppColors.subtext, fontSize: 12)),
        const SizedBox(height: 10),
        SizedBox(width: 120, height: 80, child: CustomPaint(painter: _GaugeP(connected ? vol/100 : 0, c))),
        const SizedBox(height: 4),
        Text(connected ? '${vol.toStringAsFixed(0)}%' : '–%', style: TextStyle(color: c, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(connected ? volumeLabel(vol) : 'No device', style: TextStyle(color: c, fontSize: 11)),
      ]),
    );
  }
}

class _GaugeP extends CustomPainter {
  final double f; final Color c;
  _GaugeP(this.f, this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width/2, size.height);
    final r = size.width/2-8;
    canvas.drawArc(Rect.fromCircle(center:center,radius:r),math.pi,math.pi,false,Paint()..color=AppColors.divider..style=PaintingStyle.stroke..strokeWidth=12..strokeCap=StrokeCap.round);
    if (f > 0) canvas.drawArc(Rect.fromCircle(center:center,radius:r),math.pi,f*math.pi,false,Paint()..color=c..style=PaintingStyle.stroke..strokeWidth=12..strokeCap=StrokeCap.round);
  }
  @override bool shouldRepaint(_GaugeP o) => o.f != f;
}

class _SessionCard extends StatelessWidget {
  final SessionState session; final AnimationController pulse;
  const _SessionCard({required this.session, required this.pulse});
  @override
  Widget build(BuildContext context) {
    final secs = session.elapsedSeconds.toInt();
    return Container(
      decoration: BoxDecoration(color: AppColors.card2, borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        AnimatedBuilder(animation: pulse, builder: (_,__) => Container(width:12,height:12,decoration: BoxDecoration(
          color: session.isConnected ? AppColors.safe.withOpacity(0.5+0.5*pulse.value) : AppColors.subtext,
          shape: BoxShape.circle))),
        const SizedBox(width: 10),
        Expanded(child: Text(session.isConnected ? '🎧 ${session.deviceName}' : 'No device connected',
            style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13))),
        if (session.isConnected)
          Text('${(secs~/60).toString().padLeft(2,'0')}:${(secs%60).toString().padLeft(2,'0')}',
              style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 15)),
      ]),
    );
  }
}

class _SafetyBanner extends StatelessWidget {
  final double vol; final bool connected;
  const _SafetyBanner({required this.vol, required this.connected});
  @override
  Widget build(BuildContext context) {
    Color bg, fg; String msg;
    if (connected && vol > 85) { bg=AppColors.danger.withOpacity(.12); fg=AppColors.danger; msg='🔴  Dangerous volume — risk of hearing damage!'; }
    else if (connected && vol > 70) { bg=AppColors.warn.withOpacity(.12); fg=AppColors.warn; msg='🟠  High volume — keep sessions short'; }
    else if (connected && vol > 50) { bg=AppColors.warn.withOpacity(.07); fg=AppColors.warn; msg='🟡  Moderate — stay mindful of time'; }
    else { bg=AppColors.safe.withOpacity(.12); fg=AppColors.safe; msg='🟢  Hearing is safe — volume within limits'; }
    return Container(width:double.infinity, decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(12)),
      padding:const EdgeInsets.all(14), child:Text(msg,style:TextStyle(color:fg,fontSize:13),textAlign:TextAlign.center));
  }
}
