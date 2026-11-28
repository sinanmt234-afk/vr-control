import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'core.dart';

const kBg = Color(0xFF07080B);
const kPanel = Color(0xFF12141A);
const kSilver = Color(0xFFD5DAE3);
const kDim = Color(0xFF7C8494);
const kRed = Color(0xFFE11D2E);

TextStyle head(double s, {Color c = kSilver}) =>
    GoogleFonts.orbitron(fontSize: s, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: c);
TextStyle body(double s, {Color c = kSilver, FontWeight w = FontWeight.w600}) =>
    GoogleFonts.rajdhani(fontSize: s, fontWeight: w, color: c, letterSpacing: 0.8);

Future<void> pickAction(BuildContext context, String slot) {
  final c = Ctl.i;
  return showDialog(
    context: context,
    builder: (dctx) => AlertDialog(
      backgroundColor: kPanel,
      title: Text('REMAP BUTTON', style: head(14)),
      content: Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in acts)
          ChoiceChip(
            label: Text(psName[a]!, style: body(15, c: c.bind[slot] == a ? Colors.black : kSilver)),
            selected: c.bind[slot] == a,
            selectedColor: kSilver,
            backgroundColor: const Color(0xFF1C1F27),
            onSelected: (_) {
              c.bind[slot] = a;
              c.save();
              c.refresh();
              Navigator.pop(dctx);
            },
          ),
      ]),
    ),
  );
}

class Btn extends StatefulWidget {
  final String slot;
  final Widget child;
  final double w, h;
  final bool round;
  final Color glow;
  const Btn(this.slot, this.child, {super.key, this.w = 64, this.h = 64, this.round = false, this.glow = kSilver});
  @override
  State<Btn> createState() => _BtnS();
}

class _BtnS extends State<Btn> {
  bool down = false;
  void _up() {
    if (!down) return;
    setState(() => down = false);
    Ctl.i.release(widget.slot);
  }

  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return ListenableBuilder(
      listenable: c,
      builder: (_, __) {
        final edit = c.editMode;
        return Listener(
          onPointerDown: (_) {
            if (edit) {
              pickAction(context, widget.slot);
              return;
            }
            setState(() => down = true);
            c.press(widget.slot);
          },
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: Stack(clipBehavior: Clip.none, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 60),
              width: widget.w,
              height: widget.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: widget.round ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: widget.round ? null : BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: down
                      ? [widget.glow.withAlpha(210), widget.glow.withAlpha(110)]
                      : const [Color(0xFF232733), Color(0xFF14161D)],
                ),
                border: Border.all(
                    color: down ? widget.glow : (edit ? kRed : const Color(0xFF3A3F4D)), width: edit ? 2 : 1.2),
                boxShadow: down ? [BoxShadow(color: widget.glow.withAlpha(120), blurRadius: 18)] : [],
              ),
              child: widget.child,
            ),
            if (edit)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(8)),
                  child: Text(psName[c.bind[widget.slot]] ?? '-', style: body(11, c: Colors.white)),
                ),
              ),
          ]),
        );
      },
    );
  }
}

class WheelPainter extends CustomPainter {
  @override
  void paint(Canvas cv, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2 - 4;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.17
      ..shader = const SweepGradient(colors: [
        Color(0xFFEFF2F7), Color(0xFF59606E), Color(0xFFEFF2F7), Color(0xFF59606E), Color(0xFFEFF2F7)
      ]).createShader(Rect.fromCircle(center: c, radius: r));
    cv.drawCircle(c, r - r * 0.085, rim);
    final spoke = Paint()
      ..color = const Color(0xFF9AA2B1)
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round;
    final e = r * 0.86;
    cv.drawLine(c, Offset(c.dx - e, c.dy), spoke);
    cv.drawLine(c, Offset(c.dx + e, c.dy), spoke);
    cv.drawLine(c, Offset(c.dx, c.dy + e), spoke);
    cv.drawCircle(c, r * 0.28, Paint()..color = const Color(0xFF0E1015));
    cv.drawCircle(
        c, r * 0.28, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = kSilver);
    cv.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx, c.dy - r + r * 0.085), width: r * 0.1, height: r * 0.17),
            const Radius.circular(3)),
        Paint()..color = kRed);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class Wheel extends StatefulWidget {
  final double size;
  const Wheel({super.key, required this.size});
  @override
  State<Wheel> createState() => _WheelS();
}

class _WheelS extends State<Wheel> with SingleTickerProviderStateMixin {
  double ang = 0, _from = 0;
  double? last;
  late final AnimationController ac;

  @override
  void initState() {
    super.initState();
    ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
    ac.addListener(() {
      setState(() {
        ang = _from * (1 - Curves.easeOut.transform(ac.value));
        _push();
      });
    });
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  double _a(Offset p) {
    final r = widget.size / 2;
    return math.atan2(p.dy - r, p.dx - r) * 180 / math.pi;
  }

  void _push() {
    final half = Ctl.i.lockDeg / 2;
    Ctl.i.lx = (ang / half).clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) {
        ac.stop();
        last = _a(d.localPosition);
      },
      onPanUpdate: (d) {
        final a = _a(d.localPosition);
        var delta = a - (last ?? a);
        while (delta > 180) delta -= 360;
        while (delta < -180) delta += 360;
        last = a;
        final half = Ctl.i.lockDeg / 2;
        setState(() {
          ang = (ang + delta).clamp(-half, half);
          _push();
        });
      },
      onPanEnd: (_) => _release(),
      onPanCancel: _release,
      child: Transform.rotate(
        angle: ang * math.pi / 180,
        child: CustomPaint(size: Size.square(widget.size), painter: WheelPainter()),
      ),
    );
  }

  void _release() {
    last = null;
    _from = ang;
    ac.forward(from: 0);
  }
}

class Stick extends StatefulWidget {
  final bool left;
  final double size;
  const Stick({super.key, required this.left, required this.size});
  @override
  State<Stick> createState() => _StickS();
}

class _StickS extends State<Stick> {
  Offset off = Offset.zero;

  void _upd(Offset p) {
    final r = widget.size / 2;
    final mx = widget.size * 0.27;
    var d = p - Offset(r, r);
    if (d.distance > mx) d = d / d.distance * mx;
    setState(() => off = d);
    final c = Ctl.i;
    final nx = d.dx / mx, ny = -d.dy / mx;
    if (widget.left) {
      c.lx = nx;
      c.ly = ny;
    } else {
      c.rx = nx;
      c.ry = ny;
    }
  }

  void _reset() {
    setState(() => off = Offset.zero);
    final c = Ctl.i;
    if (widget.left) {
      c.lx = 0;
      c.ly = 0;
    } else {
      c.rx = 0;
      c.ry = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size, th = s * 0.46;
    return Listener(
      onPointerDown: (e) => _upd(e.localPosition),
      onPointerMove: (e) => _upd(e.localPosition),
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF0E1015),
          border: Border.all(color: const Color(0xFF3A3F4D), width: 1.5),
        ),
        child: Stack(children: [
          Positioned(
            left: s / 2 - th / 2 + off.dx,
            top: s / 2 - th / 2 + off.dy,
            child: Container(
              width: th,
              height: th,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFFEFF2F7), Color(0xFF59606E)]),
                boxShadow: [BoxShadow(color: kSilver.withAlpha(60), blurRadius: 12)],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class GearBox extends StatelessWidget {
  const GearBox({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return ListenableBuilder(
      listenable: c,
      builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            c.manual = !c.manual;
            c.save();
            c.refresh();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kSilver.withAlpha(120)),
              color: kPanel,
            ),
            child: Text(c.manual ? 'MANUAL' : 'AUTO', style: head(11)),
          ),
        ),
        if (c.manual) ...[
          const SizedBox(width: 8),
          Btn('gdown', Text('\u25BC', style: body(20)), w: 46, h: 40),
          const SizedBox(width: 6),
          Btn('gup', Text('\u25B2', style: body(20)), w: 46, h: 40),
        ],
      ]),
    );
  }
}

class CruiseBar extends StatelessWidget {
  const CruiseBar({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return ListenableBuilder(
      listenable: c,
      builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            c.cruise = !c.cruise;
            HapticFeedback.mediumImpact();
            c.refresh();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: c.cruise ? kSilver : kPanel,
              border: Border.all(color: kSilver.withAlpha(120)),
            ),
            child: Text(c.cruise ? 'CRUISE ON' : 'CRUISE OFF', style: head(11, c: c.cruise ? Colors.black : kSilver)),
          ),
        ),
        SizedBox(
          width: 150,
          child: Slider(
            value: c.cruiseLevel,
            min: 0.1,
            max: 1.0,
            activeColor: kSilver,
            inactiveColor: const Color(0xFF2A2E3A),
            onChanged: (v) {
              c.cruiseLevel = v;
              c.refresh();
            },
            onChangeEnd: (_) => c.save(),
          ),
        ),
        Text('${(c.cruiseLevel * 100).round()}%', style: body(15)),
      ]),
    );
  }
}

class GameScaffold extends StatefulWidget {
  final String title;
  final Widget child;
  const GameScaffold({super.key, required this.title, required this.child});
  @override
  State<GameScaffold> createState() => _GSState();
}

class _GSState extends State<GameScaffold> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    Ctl.i.releaseAll();
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Ctl.i;
    return Scaffold(
      backgroundColor: kBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -0.2), radius: 1.1, colors: [Color(0xFF14171F), kBg]),
        ),
        child: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: widget.child),
            Align(
              alignment: Alignment.topCenter,
              child: ListenableBuilder(
                listenable: c,
                builder: (_, __) => Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                      color: kPanel.withAlpha(220),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF2A2E3A))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.arrow_back_ios_new, size: 16, color: kSilver),
                        onPressed: () => Navigator.pop(context)),
                    Icon(Icons.circle, size: 9, color: c.connected ? const Color(0xFF3DDC84) : kRed),
                    const SizedBox(width: 6),
                    Text(widget.title, style: head(11)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Remap buttons',
                      icon: Icon(Icons.edit, size: 16, color: c.editMode ? kRed : kSilver),
                      onPressed: () {
                        c.editMode = !c.editMode;
                        c.refresh();
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
