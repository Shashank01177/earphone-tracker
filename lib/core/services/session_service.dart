import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import 'audio_service.dart';
import 'alerts_service.dart';

class SessionState {
  final bool isConnected;
  final String deviceName;
  final double currentVolume;
  final double elapsedSeconds;
  final int? activeSessionId;
  final DateTime? sessionStart;
  const SessionState({this.isConnected=false,this.deviceName='',this.currentVolume=0,this.elapsedSeconds=0,this.activeSessionId,this.sessionStart});
  SessionState copyWith({bool? isConnected,String? deviceName,double? currentVolume,double? elapsedSeconds,int? activeSessionId,DateTime? sessionStart,bool clearSession=false}) =>
    SessionState(isConnected:isConnected??this.isConnected,deviceName:deviceName??this.deviceName,currentVolume:currentVolume??this.currentVolume,elapsedSeconds:elapsedSeconds??this.elapsedSeconds,activeSessionId:clearSession?null:(activeSessionId??this.activeSessionId),sessionStart:clearSession?null:(sessionStart??this.sessionStart));
}

class SessionService extends StateNotifier<SessionState> {
  final AppDatabase _db; final AudioService _audio; final AlertsService _alerts;
  StreamSubscription? _sub; Timer? _ticker;
  final List<double> _vols = []; double _peak = 0;
  DateTime? _highVolSince; bool _alertedHigh = false;

  SessionService(this._db, this._audio, this._alerts) : super(const SessionState()) {
    _sub = _audio.stream.listen(_onEvent);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _onEvent(AudioEvent e) {
    if (e is AudioConnected) _startSession(e.deviceName);
    else if (e is AudioDisconnected) _endSession();
    else if (e is VolumeChanged) _onVolume(e.percent);
  }

  Future<void> _startSession(String name) async {
    if (state.activeSessionId != null) await _endSession();
    final id = await _db.startSession(name);
    _vols.clear(); _peak = 0; _highVolSince = null; _alertedHigh = false;
    state = state.copyWith(isConnected:true,deviceName:name,activeSessionId:id,sessionStart:DateTime.now(),elapsedSeconds:0);
  }

  Future<void> _endSession() async {
    final id = state.activeSessionId; final start = state.sessionStart;
    if (id == null || start == null) return;
    final avg = _vols.isEmpty ? 0.0 : _vols.reduce((a,b)=>a+b)/_vols.length;
    final dur = DateTime.now().difference(start).inSeconds/60.0;
    await _db.endSession(id, avg, _peak, dur);
    state = state.copyWith(isConnected:false,clearSession:true,elapsedSeconds:0);
  }

  void _onVolume(double vol) {
    _vols.add(vol); if (vol > _peak) _peak = vol;
    if (state.activeSessionId != null) _db.addVolumeEvent(state.activeSessionId!, vol);
    if (vol > 70) { _highVolSince ??= DateTime.now(); }
    else { _highVolSince = null; _alertedHigh = false; }
    state = state.copyWith(currentVolume: vol);
  }

  void _tick() {
    if (state.sessionStart != null) state = state.copyWith(elapsedSeconds: DateTime.now().difference(state.sessionStart!).inSeconds.toDouble());
    if (!_alertedHigh && _highVolSince != null) {
      final min = DateTime.now().difference(_highVolSince!).inMinutes;
      if (min >= 20) { _alertedHigh = true; _alerts.showVolumeAlert(state.currentVolume, min); }
    }
  }

  @override
  void dispose() { _sub?.cancel(); _ticker?.cancel(); super.dispose(); }
}

final sessionServiceProvider = StateNotifierProvider<SessionService, SessionState>((ref) {
  return SessionService(ref.watch(appDatabaseProvider), ref.watch(audioServiceProvider), ref.watch(alertsServiceProvider));
});
