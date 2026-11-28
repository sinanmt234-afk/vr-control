import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';
import 'screens.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Ctl.i.load();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const ControllerApp());
}

class ControllerApp extends StatelessWidget {
  const ControllerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Controller',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: kBg,
          colorScheme: const ColorScheme.dark(primary: kSilver, secondary: kRed, surface: kPanel),
          useMaterial3: true,
        ),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final c = Ctl.i;
  late final TextEditingController ip = TextEditingController(text: c.host);

  Widget _tile(String t, String sub, IconData i, Widget page) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C1F28), Color(0xFF0F1116)]),
            border: Border.all(color: const Color(0xFF2E3340)),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 34, color: kSilver),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: head(13)),
              const SizedBox(height: 2),
              Text(sub, style: body(14, c: kDim)),
            ]),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF14171F), kBg]),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: c,
            builder: (_, __) => ListView(padding: const EdgeInsets.all(22), children: [
              const SizedBox(height: 10),
              Text('CONTROLLER', style: head(32)),
              Text('WIRELESS GAME PAD FOR PC', style: body(15, c: kDim)),
              const SizedBox(height: 26),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: kPanel, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF2A2E3A))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.circle, size: 10, color: c.connected ? const Color(0xFF3DDC84) : kRed),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c.status, style: body(16))),
                  ]),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ip,
                    keyboardType: TextInputType.number,
                    style: body(20),
                    decoration: InputDecoration(
                      labelText: 'PC IP address (shown in Controller Receiver)',
                      labelStyle: body(14, c: kDim),
                      hintText: '192.168.1.5',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: c.connected ? kRed : kSilver,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: c.connecting
                          ? null
                          : () async {
                              if (c.connected) {
                                await c.disconnect();
                                c.refresh();
                              } else {
                                FocusScope.of(context).unfocus();
                                c.connect(ip.text);
                              }
                            },
                      child: Text(c.connected ? 'DISCONNECT' : (c.connecting ? 'CONNECTING...' : 'CONNECT'),
                          style: head(13, c: c.connected ? Colors.white : Colors.black)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 22),
              Text('MODES', style: head(12, c: kDim)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.15,
                children: [
                  _tile('TOUCH WHEEL', 'Turn the wheel with your hand', Icons.album_outlined, const CarTouch()),
                  _tile('GYRO WHEEL', 'Tilt to steer + cruise', Icons.screen_rotation_alt, const CarGyro()),
                  _tile('GAMEPAD', 'PS5 style layout', Icons.sports_esports, const GamePad()),
                  _tile('SETTINGS', 'Steering, gears, mapping', Icons.tune, const SettingsPage()),
                ],
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
