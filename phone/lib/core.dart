import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

const acts = ['A','B','X','Y','LB','RB','LT','RT','L3','R3','BACK','START','GUIDE','UP','DOWN','LEFT','RIGHT'];
const psName = {
  'A':'Cross','B':'Circle','X':'Square','Y':'Triangle','LB':'L1','RB':'R1','LT':'L2','RT':'R2',
  'L3':'L3','R3':'R3','BACK':'Share','START':'Options','GUIDE':'PS',
  'UP':'D-Up','DOWN':'D-Down','LEFT':'D-Left','RIGHT':'D-Right',
};
const defBind = {
  'cross':'A','circle':'B','square':'X','triangle':'Y','l1':'LB','r1':'RB','l2':'LT','r2':'RT',
  'l3':'L3','r3':'R3','share':'BACK','options':'START','ps':'GUIDE',
  'dup':'UP','ddown':'DOWN','dleft':'LEFT','dright':'RIGHT',
  'accel':'RT','brake':'LT','gup':'RB','gdown':'LB','hbrake':'A','nitro':'X','horn':'L3','cam':'Y',
};

class Ctl extends ChangeNotifier {
  static final Ctl i = Ctl._();
  Ctl._();

  SharedPreferences? _p;
  WebSocketChannel? _ch;
  Timer? _t;
  bool connected = false, connecting = false, editMode = false, cruise = false;
  String host = '', status = 'Not connected';
  double lx = 0, ly = 0, rx = 0, ry = 0;
  final Map<String, double> slots = {};
  Map<String, String> bind = {...defBind};

  bool wheelRight = false, manual = true, haptics = true, invertGyro = false;
  double lockDeg = 270, gyroRange = 60, deadzone = 3, smooth = 0.25, cruiseLevel = 0.6;

  String _last = '';
  int _lastT = 0;

  Future<void> load() async {
    final p = _p = await SharedPreferences.getInstance();
    host = p.getString('host') ?? '';
    wheelRight = p.getBool('wheelRight') ?? false;
    manual = p.getBool('manual') ?? true;
    haptics = p.getBool('haptics') ?? true;
    invertGyro = p.getBool('invertGyro') ?? false;
    lockDeg = p.getDouble('lockDeg') ?? 270;
    gyroRange = p.getDouble('gyroRange') ?? 60;
    deadzone = p.getDouble('deadzone') ?? 3;
    smooth = p.getDouble('smooth') ?? 0.25;
    cruiseLevel = p.getDouble('cruiseLevel') ?? 0.6;
    final b = p.getString('bind');
    if (b != null) {
      try {
        bind = {...defBind, ...Map<String, String>.from(jsonDecode(b) as Map)};
      } catch (_) {}
    }
  }

  void save() {
    final p = _p;
    if (p == null) return;
    p.setString('host', host);
    p.setBool('wheelRight', wheelRight);
    p.setBool('manual', manual);
    p.setBool('haptics', haptics);
    p.setBool('invertGyro', invertGyro);
    p.setDouble('lockDeg', lockDeg);
    p.setDouble('gyroRange', gyroRange);
    p.setDouble('deadzone', deadzone);
    p.setDouble('smooth', smooth);
    p.setDouble('cruiseLevel', cruiseLevel);
    p.setString('bind', jsonEncode(bind));
  }

  void refresh() => notifyListeners();

  Future<void> connect(String h) async {
    host = h.trim();
    save();
    await disconnect();
    connecting = true;
    status = 'Connecting...';
    notifyListeners();
    try {
      final addr = host.contains(':') ? host : '$host:8765';
      final ch = WebSocketChannel.connect(Uri.parse('ws://$addr'));
      await ch.ready.timeout(const Duration(seconds: 5));
      _ch = ch;
      connected = true;
      status = 'Connected to $host';
      ch.stream.listen((_) {}, onDone: _lost, onError: (_) => _lost());
      _t = Timer.periodic(const Duration(milliseconds: 12), (_) => _tick());
    } catch (e) {
      status = 'Failed - check IP and same Wi-Fi';
    }
    connecting = false;
    notifyListeners();
  }

  void _lost() {
    _t?.cancel();
    _ch = null;
    connected = false;
    status = 'Disconnected';
    notifyListeners();
  }

  Future<void> disconnect() async {
    _t?.cancel();
    try {
      await _ch?.sink.close();
    } catch (_) {}
    _ch = null;
    connected = false;
    status = 'Not connected';
  }

  Map<String, double> _acts() {
    final r = <String, double>{};
    slots.forEach((s, v) {
      if (v > 0) {
        final a = bind[s];
        if (a != null) r[a] = math.max(r[a] ?? 0, v);
      }
    });
    if (cruise) {
      final a = bind['accel']!;
      r[a] = math.max(r[a] ?? 0, cruiseLevel);
    }
    return r;
  }

  double _r(double v) => (v * 1000).round() / 1000;

  void _tick() {
    final ch = _ch;
    if (ch == null) return;
    final a = _acts().map((k, v) => MapEntry(k, _r(v)));
    final msg = jsonEncode({'lx': _r(lx), 'ly': _r(ly), 'rx': _r(rx), 'ry': _r(ry), 'a': a});
    final now = DateTime.now().millisecondsSinceEpoch;
    if (msg != _last || now - _lastT > 250) {
      _last = msg;
      _lastT = now;
      try {
        ch.sink.add(msg);
      } catch (_) {}
    }
  }

  void press(String slot, [double v = 1.0]) {
    slots[slot] = v;
    if (haptics) HapticFeedback.selectionClick();
    if (slot == 'brake' && cruise) {
      cruise = false;
      notifyListeners();
    }
  }

  void release(String slot) => slots.remove(slot);

  void releaseAll() {
    slots.clear();
    lx = ly = rx = ry = 0;
    cruise = false;
    editMode = false;
  }
}
