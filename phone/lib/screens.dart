import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'core.dart';
import 'widgets.dart';

Widget _pedalLabel(IconData i, String t, {Color c = kSilver}) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [Icon(i, color: c, size: 30), const SizedBox(height: 6), Text(t, style: head(11, c: c))],
    );

// ---------------------------------------------------------------- TOUCH WHEEL
class CarTouch extends StatelessWidget {
  const CarTouch({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return GameScaffold(
      title: 'TOUCH WHEEL',
      child: ListenableBuilder(
        listenable: c,
        builder: (_, __) => LayoutBuilder(builder: (_, b) {
          final h = b.maxHeight;
          final ws = math.min(h * 0.82, b.maxWidth * 0.36);
          final wr = c.wheelRight;
          return Stack(children: [
            Align(
              alignment: wr ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 28), child: Wheel(size: ws)),
            ),
            Align(
              alignment: wr ? Alignment.centerLeft : Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Btn('brake', _pedalLabel(Icons.stop_circle_outlined, 'BRAKE', c: kRed),
                      w: 84, h: h * 0.5, glow: kRed),
                  const SizedBox(width: 16),
                  Btn('accel', _pedalLabel(Icons.speed, 'GAS'), w: 96, h: h * 0.64),
                ]),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.35),
              child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                Btn('hbrake', Text('E-BRAKE', style: head(10)), w: 92, h: 44),
                Btn('nitro', Text('NITRO', style: head(10)), w: 92, h: 44),
                Btn('horn', Text('HORN', style: head(10)), w: 92, h: 44),
                Btn('cam', Text('CAMERA', style: head(10)), w: 92, h: 44),
              ]),
            ),
            const Align(
              alignment: Alignment.topRight,
              child: Padding(padding: EdgeInsets.only(top: 8, right: 12), child: GearBox()),
            ),
          ]);
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------- GYRO WHEEL
class CarGyro extends StatefulWidget {
  const CarGyro({super.key});
  @override
  State<CarGyro> createState() => _CarGyroState();
}

class _CarGyroState extends State<CarGyro> {
  StreamSubscription? sub;
  double? base;
  double filt = 0, deg = 0;

  @override
  void initState() {
    super.initState();
    sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(_on);
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  void _on(AccelerometerEvent e) {
    if (math.sqrt(e.x * e.x + e.y * e.y) < 2.5) return; // phone lying flat
    final th = math.atan2(e.y, e.x) * 180 / math.pi;
    base ??= th;
    var d = th - base!;
    while (d > 180) d -= 360;
    while (d < -180) d += 360;
    final c = Ctl.i;
    if (c.invertGyro) d = -d;
    final range = c.gyroRange, dz = c.deadzone;
    double t = d.abs() < dz ? 0 : d.sign * (d.abs() - dz) / (range - dz);
    t = t.clamp(-1.0, 1.0);
    filt = filt * c.smooth + t * (1 - c.smooth);
    c.lx = filt;
    if (mounted) setState(() => deg = filt * c.lockDeg / 2);
  }

  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return GameScaffold(
      title: 'GYRO WHEEL',
      child: LayoutBuilder(builder: (_, b) {
        final h = b.maxHeight;
        final ws = math.min(h * 0.62, b.maxWidth * 0.3);
        return Stack(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Btn('brake', _pedalLabel(Icons.stop_circle_outlined, 'BRAKE', c: kRed),
                  w: 110, h: h * 0.62, glow: kRed),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 28),
              child: Btn('accel', _pedalLabel(Icons.speed, 'GAS'), w: 120, h: h * 0.6),
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.15),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Transform.rotate(
                angle: deg * math.pi / 180,
                child: CustomPaint(size: Size.square(ws), painter: WheelPainter()),
              ),
              const SizedBox(height: 4),
              Text('${(filt * 100).round()}%', style: head(12, c: kDim)),
            ]),
          ),
          Align(
            alignment: const Alignment(0, 0.95),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => base = null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: kPanel,
                      border: Border.all(color: kSilver.withAlpha(120))),
                  child: Text('CENTER', style: head(11)),
                ),
              ),
              const SizedBox(width: 10),
              const CruiseBar(),
            ]),
          ),
          Align(
            alignment: Alignment.topRight,
            child: Padding(padding: const EdgeInsets.only(top: 8, right: 12), child: const GearBox()),
          ),
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, left: 12),
              child: ListenableBuilder(
                listenable: c,
                builder: (_, __) => Wrap(spacing: 8, children: [
                  Btn('hbrake', Text('E-BRAKE', style: head(9)), w: 78, h: 38),
                  Btn('nitro', Text('NITRO', style: head(9)), w: 66, h: 38),
                ]),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

// ---------------------------------------------------------------- GAMEPAD (PS5)
class GamePad extends StatelessWidget {
  const GamePad({super.key});

  Widget _sym(String s, Color c) => Text(s, style: TextStyle(fontSize: 26, color: c, fontWeight: FontWeight.w700));

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'GAMEPAD',
      child: LayoutBuilder(builder: (_, b) {
        final h = b.maxHeight, w = b.maxWidth;
        final d = h * 0.13;
        final ss = h * 0.4;
        Widget cluster(Map<String, Widget> m, List<Offset> pos) => SizedBox(
              width: d * 3,
              height: d * 3,
              child: Stack(children: [
                for (var i = 0; i < m.length; i++)
                  Positioned(left: pos[i].dx * d, top: pos[i].dy * d, child: m.values.elementAt(i)),
              ]),
            );
        Widget dp(String s, IconData i) => Btn(s, Icon(i, color: kSilver), w: d, h: d);
        return Stack(children: [
          Positioned(left: w * 0.05, top: 8, child: Btn('l2', Text('L2', style: head(13)), w: 96, h: 40)),
          Positioned(left: w * 0.05, top: 56, child: Btn('l1', Text('L1', style: head(13)), w: 96, h: 40)),
          Positioned(right: w * 0.05, top: 8, child: Btn('r2', Text('R2', style: head(13)), w: 96, h: 40)),
          Positioned(right: w * 0.05, top: 56, child: Btn('r1', Text('R1', style: head(13)), w: 96, h: 40)),
          Positioned(
            left: w * 0.08,
            top: h * 0.3,
            child: cluster({
              'u': dp('dup', Icons.keyboard_arrow_up),
              'l': dp('dleft', Icons.keyboard_arrow_left),
              'r': dp('dright', Icons.keyboard_arrow_right),
              'd': dp('ddown', Icons.keyboard_arrow_down),
            }, const [Offset(1, 0), Offset(0, 1), Offset(2, 1), Offset(1, 2)]),
          ),
          Positioned(
            right: w * 0.08,
            top: h * 0.3,
            child: cluster({
              't': Btn('triangle', _sym('\u25B3', const Color(0xFF3DDC84)), w: d, h: d, round: true),
              's': Btn('square', _sym('\u25A1', const Color(0xFFFF6FB5)), w: d, h: d, round: true),
              'c': Btn('circle', _sym('\u25CB', kRed), w: d, h: d, round: true),
              'x': Btn('cross', _sym('\u2715', const Color(0xFF5AA9FF)), w: d, h: d, round: true),
            }, const [Offset(1, 0), Offset(0, 1), Offset(2, 1), Offset(1, 2)]),
          ),
          Positioned(left: w * 0.30, bottom: h * 0.05, child: Stick(left: true, size: ss)),
          Positioned(right: w * 0.30, bottom: h * 0.05, child: Stick(left: false, size: ss)),
          Align(
            alignment: const Alignment(0, -0.1),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Btn('share', Text('SHARE', style: head(9)), w: 64, h: 36),
              const SizedBox(width: 10),
              Btn('ps', Text('PS', style: head(14)), w: 50, h: 50, round: true),
              const SizedBox(width: 10),
              Btn('options', Text('OPTIONS', style: head(9)), w: 64, h: 36),
            ]),
          ),
          Align(
            alignment: const Alignment(0, 0.35),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Btn('l3', Text('L3', style: head(11)), w: 44, h: 44, round: true),
              const SizedBox(width: 18),
              Btn('r3', Text('R3', style: head(11)), w: 44, h: 44, round: true),
            ]),
          ),
        ]);
      }),
    );
  }
}

// ---------------------------------------------------------------- SETTINGS
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  final c = Ctl.i;

  Widget _slider(String t, double v, double mn, double mx, String unit, void Function(double) f) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$t  -  ${v.toStringAsFixed(v < 2 ? 2 : 0)}$unit', style: body(17)),
          Slider(
            value: v.clamp(mn, mx),
            min: mn,
            max: mx,
            activeColor: kSilver,
            inactiveColor: const Color(0xFF2A2E3A),
            onChanged: (x) => setState(() {
              f(x);
              c.save();
            }),
          ),
        ]),
      );

  Widget _switch(String t, String sub, bool v, void Function(bool) f) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: kSilver,
        title: Text(t, style: body(18)),
        subtitle: Text(sub, style: body(14, c: kDim)),
        value: v,
        onChanged: (x) => setState(() {
          f(x);
          c.save();
        }),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        iconTheme: const IconThemeData(color: kSilver),
        title: Text('SETTINGS', style: head(16)),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text('STEERING', style: head(12, c: kDim)),
        _switch('Wheel on right side', 'Match the steering side of your game. Pedals go to the opposite side.',
            c.wheelRight, (v) => c.wheelRight = v),
        _slider('Touch wheel lock-to-lock', c.lockDeg, 180, 900, '\u00B0', (v) => c.lockDeg = v),
        _slider('Gyro tilt for full lock', c.gyroRange, 20, 120, '\u00B0', (v) => c.gyroRange = v),
        _slider('Gyro deadzone', c.deadzone, 0, 15, '\u00B0', (v) => c.deadzone = v),
        _slider('Gyro smoothing', c.smooth, 0, 0.9, '', (v) => c.smooth = v),
        _switch('Invert gyro direction', 'Turn on if steering goes the wrong way', c.invertGyro, (v) => c.invertGyro = v),
        const SizedBox(height: 12),
        Text('DRIVING', style: head(12, c: kDim)),
        _switch('Manual gearbox', 'Off = automatic (gear buttons hidden)', c.manual, (v) => c.manual = v),
        _slider('Cruise throttle level', c.cruiseLevel, 0.1, 1.0, '', (v) => c.cruiseLevel = v),
        _switch('Haptic feedback', 'Vibrate on button press', c.haptics, (v) => c.haptics = v),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)),
          onPressed: () {
            setState(() {
              c.bind = {...defBind};
              c.save();
            });
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('Buttons reset to default', style: body(15))));
          },
          child: Text('RESET ALL BUTTON MAPPING', style: head(12, c: kRed)),
        ),
        const SizedBox(height: 8),
        Text('Tip: open any control screen and tap the pencil icon on top to remap buttons.',
            style: body(14, c: kDim)),
      ]),
    );
  }
}
