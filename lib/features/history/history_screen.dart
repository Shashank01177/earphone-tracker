import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../shared/theme.dart';
import '../../core/database/app_database.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  List<Map<String,dynamic>> _week = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final d = await ref.read(appDatabaseProvider).getWeeklyData();
    if (mounted) setState(() { _week = d; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final totalMin = _week.fold<double>(0,(s,d)=>s+(d['total_minutes'] as double));
    final sessions = _week.fold<int>(0,(s,d)=>s+(d['session_count'] as int));
    final daysWith = _week.where((d)=>(d['total_minutes'] as double)>0).length;
    final avgMin = daysWith>0 ? totalMin/daysWith : 0.0;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: _loading
        ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
        : RefreshIndicator(onRefresh: _load, color: AppColors.accent,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Usage History', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                Row(children: [
                  _card('${(totalMin/60).toStringAsFixed(1)}h', 'This Week', AppColors.accent),
                  const SizedBox(width: 8),
                  _card('${avgMin.toStringAsFixed(0)}m', 'Daily Avg', AppColors.safe),
                  const SizedBox(width: 8),
                  _card('$sessions', 'Sessions', AppColors.warn),
                ]),
                const SizedBox(height: 16),
                _chartCard('Daily Usage (minutes)', SizedBox(height:180, child: BarChart(_buildBar()))),
                const SizedBox(height: 14),
                _chartCard('Average Volume (%)', SizedBox(height:140, child: LineChart(_buildLine()))),
              ]),
            ),
          ),
      ),
    );
  }

  Widget _card(String val, String label, Color c) => Expanded(
    child: Container(decoration:BoxDecoration(color:AppColors.card,borderRadius:BorderRadius.circular(12)),
      padding:const EdgeInsets.symmetric(vertical:14),
      child:Column(children:[Text(val,style:TextStyle(color:c,fontSize:18,fontWeight:FontWeight.bold)),
        Text(label,style:const TextStyle(color:AppColors.subtext,fontSize:10))])));

  Widget _chartCard(String title, Widget chart) => Container(
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 13)),
      const SizedBox(height: 16),
      chart,
    ]),
  );

  BarChartData _buildBar() {
    final maxY = _week.fold<double>(10,(m,d)=>(d['total_minutes'] as double)>m?d['total_minutes'] as double:m);
    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxY*1.3,
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(
        getTooltipItem:(group,_,rod,__)=>BarTooltipItem('${_week[group.x]['label']}\n${rod.toY.toStringAsFixed(0)}m',const TextStyle(color:AppColors.text,fontSize:12)))),
      titlesData: FlTitlesData(
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles:false)),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles:true, reservedSize:24,
          getTitlesWidget:(v,_){final i=v.toInt();if(i<0||i>=_week.length)return const SizedBox();return Text(_week[i]['label'],style:const TextStyle(color:AppColors.subtext,fontSize:11));}))),
      gridData: FlGridData(show:true,drawVerticalLine:false,getDrawingHorizontalLine:(_)=>const FlLine(color:AppColors.divider,strokeWidth:0.6)),
      borderData: FlBorderData(show:false),
      barGroups: List.generate(_week.length,(i){
        final min=(_week[i]['total_minutes'] as double);
        final c=min==0?AppColors.divider:min<120?AppColors.safe:min<300?AppColors.warn:AppColors.danger;
        return BarChartGroupData(x:i,barRods:[BarChartRodData(toY:min,color:c,width:18,borderRadius:const BorderRadius.vertical(top:Radius.circular(6)))]);
      }),
    );
  }

  LineChartData _buildLine() {
    final spots = List.generate(_week.length,(i)=>FlSpot(i.toDouble(),(_week[i]['avg_vol'] as double)));
    return LineChartData(
      minY:0,maxY:100,
      lineBarsData:[LineChartBarData(spots:spots,isCurved:true,color:AppColors.accent,barWidth:2.5,
        belowBarData:BarAreaData(show:true,color:AppColors.accent.withOpacity(.1)),
        dotData:FlDotData(getDotPainter:(_,__,___,i)=>FlDotCirclePainter(radius:4,color:volumeColor(_week[i]['avg_vol'] as double),strokeWidth:0)))],
      extraLinesData:ExtraLinesData(horizontalLines:[HorizontalLine(y:70,color:AppColors.warn.withOpacity(.5),strokeWidth:1,dashArray:[4,4],
        label:HorizontalLineLabel(show:true,labelResolver:(_)=>'70%',style:const TextStyle(color:AppColors.warn,fontSize:10)))]),
      titlesData:FlTitlesData(
        leftTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
        rightTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
        topTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
        bottomTitles:AxisTitles(sideTitles:SideTitles(showTitles:true,reservedSize:22,
          getTitlesWidget:(v,_){final i=v.toInt();if(i<0||i>=_week.length)return const SizedBox();return Text(_week[i]['label'],style:const TextStyle(color:AppColors.subtext,fontSize:11));}))),
      gridData:FlGridData(show:true,drawVerticalLine:false,getDrawingHorizontalLine:(_)=>const FlLine(color:AppColors.divider,strokeWidth:0.6)),
      borderData:FlBorderData(show:false),
    );
  }
}
