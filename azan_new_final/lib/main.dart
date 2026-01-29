import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math';

void main() => runApp(const MaterialApp(home: MoazzenApp(), debugShowCheckedModeBanner: false));

class MoazzenApp extends StatefulWidget {
  const MoazzenApp({super.key});
  @override
  State<MoazzenApp> createState() => _MoazzenAppState();
}

class _MoazzenAppState extends State<MoazzenApp> {
  final AudioPlayer _player = AudioPlayer();
  Map<String, String> _prayerTimes = {};
  double _temp = 25.0, _press = 1013.25, _alt = 0.0;
  bool _isLoading = false;

  // المعادلات الفيزيائية لدرجة الحرارة والضغط (صفحة 1)
  void _applyPhysics(double h) {
    const double tSL = 298.15; // درجة الحرارة عند سطح البحر بالكلفن
    const double pSL = 1013.25; // الضغط الجوي عند سطح البحر
    double thK = tSL - (0.0065 * h); // معادلة الحرارة حسب الارتفاع
    double ph = pSL * pow((1 - (0.0341625784 * h / tSL)), 1.0); // معادلة الضغط
    setState(() {
      _alt = h;
      _temp = thK - 273.15; // تحويل لمئوي
      _press = ph;
    });
  }

  // حساب المواقيت الفلكية بدقة البحث (زوايا مصر وتصحيح الأفق)
  void _calculateTimes(double lat, double lng, double h) {
    DateTime now = DateTime.now();
    double d = now.day.toDouble(), m = now.month.toDouble(), y = now.year.toDouble();
    if (m <= 2) { m += 12; y -= 1; }
    double b = (2 - (y / 100).floor() + (y / 400).floor()) as double;
    double jd = (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
    double n = jd - 2451545.0;
    double g = 357.528 + 0.9856003 * n;
    double ls = 280.461 + 0.9856474 * n;
    double lambda = ls + 1.915 * sin(g * pi / 180) + 0.02 * sin(2 * g * pi / 180);
    double epsilon = 23.439 - 0.0000004 * n;
    double alpha = atan2(cos(epsilon * pi / 180) * sin(lambda * pi / 180), cos(lambda * pi / 180)) * 180 / pi;
    double delta = asin(sin(epsilon * pi / 180) * sin(lambda * pi / 180)) * 180 / pi;
    double eot = (ls - alpha) * 4;
    double lDiff = (lng - (lng / 15).floor() * 15) / 15;
    double tZohr = 12 + lDiff - (eot / 60);
    double dhtp = 0.03534 * sqrt(h); // تصحيح انخفاض الأفق للارتفاع h

    double hourAngle(double angle) {
      double cosH = (sin(angle * pi / 180) - sin(lat * pi / 180) * sin(delta * pi / 180)) / (cos(lat * pi / 180) * cos(delta * pi / 180));
      return acos(cosH) * 180 / pi / 15;
    }

    setState(() {
      _prayerTimes = {
        "الفجر": _format(tZohr - hourAngle(-19.5)), // زاوية الفجر في مصر
        "الشروق": _format(tZohr - hourAngle(-0.8333 - dhtp)),
        "الظهر": _format(tZohr),
        "العصر": _format(tZohr + hourAngle(atan(1 + tan((lat - delta).abs() * pi / 180)) * 180 / pi)),
        "المغرب": _format(tZohr + hourAngle(-0.8333 - dhtp)),
        "العشاء": _format(tZohr + hourAngle(-17.5)), // زاوية العشاء في مصر
      };
    });
  }

  String _format(double decimal) {
    int h = decimal.floor() % 24;
    int m = ((decimal - decimal.floor()) * 60).round();
    return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}";
  }

  Future<void> _init() async {
    setState(() => _isLoading = true);
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission != LocationPermission.denied) {
      Position p = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      _applyPhysics(p.altitude);
      _calculateTimes(p.latitude, p.longitude, p.altitude);
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 20),
          _buildInfoCard(),
          Expanded(child: _isLoading ? const Center(child: CircularProgressIndicator()) : _buildList()),
          _buildActionButtons(),
        ]),
      ),
    );
  }

  Widget _buildInfoCard() => Container(
    margin: const EdgeInsets.all(15), padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _statItem("الحرارة", "${_temp.toStringAsFixed(1)}°C"),
      _statItem("الضغط", "${_press.toStringAsFixed(0)} mb"),
      _statItem("الارتفاع", "${_alt.toStringAsFixed(0)} م"),
    ]),
  );

  Widget _statItem(String l, String v) => Column(children: [Text(l, style: const TextStyle(color: Colors.white70)), Text(v, style: const TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold))]);

  Widget _buildList() => ListView(children: _prayerTimes.entries.map((e) => Card(color: Colors.white, margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: ListTile(title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)), trailing: Text(e.value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue))))).toList());

  Widget _buildActionButtons() => Padding(padding: const EdgeInsets.all(20), child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
    ElevatedButton.icon(onPressed: () => _player.play(AssetSource('sounds/azan.mp3')), icon: const Icon(Icons.volume_up), label: const Text("معاينة")),
    FloatingActionButton(onPressed: _init, backgroundColor: Colors.amber, child: const Icon(Icons.refresh, color: Colors.black)),
  ]));
}