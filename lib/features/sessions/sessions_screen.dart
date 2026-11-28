import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/theme.dart';
import '../../core/database/app_database.dart';

class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});
  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  List<Session> _sessions = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final rows = await ref.read(appDatabaseProvider).getAllSessions(limit:200);
    if (mounted) setState(() { _sessions = rows; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final Map<String,List<Session>> groups = {};
    for (final s in _sessions) groups.putIfAbsent(s.startTime.substring(0,10),()=>[]).add(s);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20,20,20,8),
          child: Text('Sessions', style: Theme.of(context).textTheme.titleLarge)),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _sessions.isEmpty
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: const [
                Icon(Icons.headphones_outlined, color: AppColors.subtext, size: 56),
                SizedBox(height: 12),
                Text('No sessions yet', style: TextStyle(color: AppColors.subtext, fontSize: 16)),
                SizedBox(height: 6),
                Text('Connect your earphones to start tracking', style: TextStyle(color: AppColors.subtext, fontSize: 12)),
              ]))
            : RefreshIndicator(onRefresh: _load, color: AppColors.accent,
                child: ListView(padding: const EdgeInsets.symmetric(horizontal:16),
                  children: groups.entries.map((e) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.symmetric(vertical:10),
                      child: Text(_dayHeader(e.key), style: const TextStyle(color:AppColors.accent,fontWeight:FontWeight.bold,fontSize:13))),
                    ...e.value.map((s) => _SessionRow(s)),
                  ])).toList()))),
      ])),
    );
  }

  String _dayHeader(String d) {
    try {
      final dt = DateTime.parse(d); final now = DateTime.now();
      if (dt.day==now.day&&dt.month==now.month&&dt.year==now.year) return 'Today';
      final yesterday = now.subtract(const Duration(days:1));
      if (dt.day==yesterday.day&&dt.month==yesterday.month&&dt.year==yesterday.year) return 'Yesterday';
      const days=['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
      const months=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${days[dt.weekday-1]}, ${dt.day} ${months[dt.month-1]}';
    } catch(_) { return d; }
  }
}

class _SessionRow extends StatelessWidget {
  final Session s;
  const _SessionRow(this.s);

  String _time(String iso) {
    try { final d=DateTime.parse(iso); final h=d.hour%12==0?12:d.hour%12; return '$h:${d.minute.toString().padLeft(2,'0')} ${d.hour<12?'AM':'PM'}'; }
    catch(_) { return '?'; }
  }

  String _dur(double m) {
    m = m.clamp(0,double.infinity);
    final h=m~/60; final min=(m%60).toInt();
    if(h>0) return '${h}h ${min}m'; if(min>0) return '${min}m'; return '${(m*60).toInt()}s';
  }

  @override
  Widget build(BuildContext context) {
    final vc = volumeColor(s.avgVolume);
    return Container(
      margin: const EdgeInsets.only(bottom:8),
      decoration: BoxDecoration(color:AppColors.card,borderRadius:BorderRadius.circular(14)),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_time(s.startTime)} → ${s.endTime!=null?_time(s.endTime!):'Active'}',
            style: const TextStyle(color:AppColors.text,fontWeight:FontWeight.w600,fontSize:13)),
          const SizedBox(height:4),
          Row(children: [const Icon(Icons.headphones,color:AppColors.subtext,size:13),const SizedBox(width:4),
            Text(s.deviceName,style:const TextStyle(color:AppColors.subtext,fontSize:12))]),
          const SizedBox(height:8),
          Row(children: [
            Expanded(child: ClipRRect(borderRadius:BorderRadius.circular(4),
              child: LinearProgressIndicator(value:s.avgVolume/100,backgroundColor:AppColors.divider,color:vc,minHeight:6))),
            const SizedBox(width:8),
            Text('avg ${s.avgVolume.toStringAsFixed(0)}%  peak ${s.peakVolume.toStringAsFixed(0)}%',
              style:const TextStyle(color:AppColors.subtext,fontSize:10)),
          ]),
        ])),
        const SizedBox(width:10),
        Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
          decoration:BoxDecoration(color:AppColors.accent.withOpacity(.18),borderRadius:BorderRadius.circular(8)),
          child:Text(_dur(s.durationMinutes),style:const TextStyle(color:AppColors.accent,fontWeight:FontWeight.bold,fontSize:12))),
      ]),
    );
  }
}
