import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import '../../core/app_colors.dart';
import '../features/aura_ai_sheet.dart'; // 🔥 Import AI
import '../features/safety_tips_screen.dart'; // 🔥 Import Safety Tips

class SafetyTab extends StatefulWidget {
  const SafetyTab({super.key});

  @override
  State<SafetyTab> createState() => _SafetyTabState();
}

class _SafetyTabState extends State<SafetyTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // 🔥 LIVE DATA
  String _timeString = "--:--";
  String _dateString = "Loading...";
  String _locationString = "Locating..."; // Default Status

  // 🌤️ WEATHER DATA
  String _currentTemp = "--";
  int _weatherCode = 0;
  Map<String, dynamic>? _fullWeatherData;
  bool _weatherLoading = true;

  Timer? _timer;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isRinging = false;
  StreamSubscription? _alarmSubscription;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) => _updateTime());

    // 🔥 MASTER STARTUP
    _initSystem();
    _listenForAlarms();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      lowerBound: 0.9,
      upperBound: 1.1,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _alarmSubscription?.cancel();
    _pulseController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _updateTime() {
    final DateTime now = DateTime.now();
    if (mounted) {
      setState(() {
        _timeString = DateFormat('hh:mm a').format(now);
        _dateString = DateFormat('EEEE, d MMMM').format(now);
      });
    }
  }

  // ==========================================
  // 🌍 PHD LEVEL LOCATION ENGINE (Smart Fallback)
  // ==========================================
  Future<void> _initSystem() async {
    if (mounted) setState(() => _locationString = "Getting GPS...");

    // 1. Get Coordinates (Robust Method)
    Position? position = await _determinePosition();

    if (position != null) {
      // 2. Decode City Name
      await _getCityName(position);

      // 3. Fetch Weather (Using confirmed location)
      await _fetchWeather(position);
    } else {
      if (mounted) setState(() => _locationString = "Location Failed");
    }
  }

  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if GPS is on
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) setState(() => _locationString = "GPS is OFF");
      return null;
    }

    // Check Permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) setState(() => _locationString = "No Permission");
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _locationString = "Perm Denied");
      return null;
    }

    // 🔥 SMART LOCATION FETCHING
    try {
      // Step A: Try High Accuracy (Timeout: 5 seconds)
      return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5));
    } catch (e) {
      // Step B: If Timeout/Error, Try Last Known Position (Instant)
      print("High Accuracy Failed, Trying Last Known...");
      return await Geolocator.getLastKnownPosition();
    }
  }

  Future<void> _getCityName(Position pos) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String city =
            place.locality ?? place.subAdministrativeArea ?? "Unknown City";
        String country = place.country ?? "";
        if (mounted) setState(() => _locationString = "$city, $country");
      }
    } catch (e) {
      // If Geocoding fails (No Internet), show Lat/Lng
      if (mounted)
        setState(() => _locationString =
            "${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}");
    }
  }

  Future<void> _fetchWeather(Position pos) async {
    try {
      final url = Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=${pos.latitude}&longitude=${pos.longitude}&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _currentTemp = "${data['current']['temperature_2m'].round()}°C";
            _weatherCode = data['current']['weather_code'];
            _fullWeatherData = data;
            _weatherLoading = false;
          });
        }
      }
    } catch (e) {
      print("Weather Error: $e");
      if (mounted) setState(() => _weatherLoading = false);
    }
  }

  // 🔔 ALARM & SOS LOGIC (Kept Same)
  void _listenForAlarms() {
    if (currentUser == null) return;
    _alarmSubscription = FirebaseFirestore.instance
        .collection('smart_alarms')
        .where('status', whereIn: ['SCHEDULED', 'RINGING'])
        .snapshots()
        .listen((snapshot) {
          for (var doc in snapshot.docs) {
            DateTime triggerTime = (doc['triggerTime'] as Timestamp).toDate();
            if (DateTime.now().isAfter(triggerTime) ||
                doc['status'] == 'RINGING') {
              if (doc['targetUid'] == currentUser!.uid && !_isRinging)
                _startRinging(doc, isSender: false);
              else if (doc['senderUid'] == currentUser!.uid && !_isRinging)
                _startRinging(doc, isSender: true);
            }
          }
        });
  }

  void _startRinging(DocumentSnapshot doc, {required bool isSender}) async {
    setState(() => _isRinging = true);
    if (!isSender) {
      FirebaseFirestore.instance
          .collection('smart_alarms')
          .doc(doc.id)
          .update({'status': 'RINGING'});
      await _audioPlayer.play(UrlSource(
          'https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'));
      _audioPlayer.setReleaseMode(ReleaseMode.loop);
    }
    if (mounted) _showAlert(doc, isSender);
  }

  void _showAlert(DocumentSnapshot doc, bool isSender) {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
              canPop: false,
              child: AlertDialog(
                backgroundColor:
                    isSender ? Colors.orange.shade800 : Colors.red.shade900,
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.alarm_on, size: 60, color: Colors.white),
                  Text(isSender ? "WAKING UP!" : "WAKE UP!",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  ElevatedButton(
                      onPressed: () {
                        _audioPlayer.stop();
                        setState(() => _isRinging = false);
                        FirebaseFirestore.instance
                            .collection('smart_alarms')
                            .doc(doc.id)
                            .update({'status': 'COMPLETED'});
                        Navigator.pop(ctx);
                      },
                      child: const Text("STOP"))
                ]),
              ),
            ));
  }

  Future<void> _triggerSOS(String familyCode, String myName) async {
    await FirebaseFirestore.instance.collection('alerts').add({
      'familyCode': familyCode,
      'victimName': myName,
      'victimUid': currentUser!.uid,
      'type': 'SOS',
      'status': 'ACTIVE',
      'timestamp': FieldValue.serverTimestamp(),
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("🚨 SOS SENT!"), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .snapshots(),
      builder: (context, userSnap) {
        if (!userSnap.hasData)
          return const Center(child: CircularProgressIndicator());
        var userData = userSnap.data!.data() as Map<String, dynamic>;
        String role = userData['familyRole'] ?? 'Member';
        String familyCode = userData['familyCode'] ?? '';
        String myName = userData['nickname'] ?? 'User';
        bool isElder =
            ['Grandpa', 'Grandma', 'Father', 'Mother'].contains(role);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAuraAI(context), // 🔥 LINKED TO AI SHEET
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.auto_awesome, color: Colors.white),
            label: const Text("Aura AI", style: TextStyle(color: Colors.white)),
          ),
          body: Stack(
            children: [
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. LIVE DASHBOARD (Time, Location, Weather)
                      _buildLiveDashboard(),
                      const SizedBox(height: 25),

                      // 2. SOS / MONITOR (Preserved)
                      if (isElder)
                        _buildSOSPanel(familyCode, myName)
                      else
                        _buildGuardianMonitor(),
                      const SizedBox(height: 25),

                      // 3. AD SPACE
                      _buildAdSpace(),
                      const SizedBox(height: 25),

                      // 4. UTILITIES
                      const Text("Smart Tools",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 15),
                      _buildUtilityGrid(familyCode, myName),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // WIDGETS
  Widget _buildLiveDashboard() {
    IconData wIcon = _getWeatherIcon(_weatherCode);
    return GestureDetector(
      onTap: _showDetailedWeather,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(_timeString,
                      style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary)),
                  Text(_dateString,
                      style: const TextStyle(fontSize: 14, color: Colors.grey)),
                ])),
            Container(height: 50, width: 1, color: Colors.grey.shade300),
            const SizedBox(width: 15),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(children: [
                Icon(wIcon, color: Colors.amber, size: 28),
                const SizedBox(width: 5),
                Text(_currentTemp,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold))
              ]),
              const SizedBox(height: 5),
              Row(children: [
                const Icon(Icons.location_on, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                // Address + Refresh Button
                SizedBox(
                    width: 80,
                    child: Text(_locationString,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey))),
                GestureDetector(
                    onTap: _initSystem,
                    child: const Icon(Icons.refresh,
                        size: 16, color: Colors.blueAccent))
              ])
            ])
          ],
        ),
      ),
    );
  }

  Widget _buildAdSpace() {
    return Container(
      height: 90,
      width: double.infinity,
      decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey.shade300)),
      child: Stack(children: [
        const Center(
            child: Text("Google Ad Space",
                style: TextStyle(
                    color: Colors.grey, fontWeight: FontWeight.bold))),
        Positioned(
            top: 5,
            right: 5,
            child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                color: Colors.grey.shade200,
                child: const Text("AD", style: TextStyle(fontSize: 8))))
      ]),
    );
  }

  Widget _buildSOSPanel(String code, String name) {
    return Center(
        child: GestureDetector(
            onLongPress: () => _triggerSOS(code, name),
            child: ScaleTransition(
                scale: _pulseController,
                child: Container(
                    height: 180,
                    width: 180,
                    decoration: BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.red.withOpacity(0.5),
                              blurRadius: 30,
                              spreadRadius: 10)
                        ],
                        gradient: const LinearGradient(
                            colors: [Color(0xFFFF512F), Color(0xFFDD2476)])),
                    child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sos_rounded,
                              size: 50, color: Colors.white),
                          Text("HOLD SOS",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18))
                        ])))));
  }

  Widget _buildGuardianMonitor() {
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green.shade200)),
        child: const Column(children: [
          Icon(Icons.security, size: 40, color: Colors.green),
          SizedBox(height: 10),
          Text("System Active",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
          Text("Monitoring Safety Status", style: TextStyle(color: Colors.grey))
        ]));
  }

  Widget _buildUtilityGrid(String familyCode, String myName) {
    return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 1.5,
        children: [
          _toolBtn(Icons.alarm_add, "Smart Alarm", Colors.redAccent,
              () => _openSmartAlarmScheduler(familyCode, myName)),
          _toolBtn(Icons.calculate, "Calculator", Colors.blue, _openCalculator),
          _toolBtn(
              Icons.calendar_month, "Calendar", Colors.orange, _openCalendar),
          // 🔥 SAFETY TIPS (Replaced Currency)
          _toolBtn(Icons.shield, "Protocols", Colors.teal, () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SafetyTipsScreen()));
          }),
        ]);
  }

  Widget _toolBtn(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
        onTap: onTap,
        child: Container(
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 5)
                ]),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 10),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold))
            ])));
  }

  // --- Helpers ---
  void _showDetailedWeather() {
    if (_fullWeatherData == null) return;
    var current = _fullWeatherData!['current'];
    List daily = _fullWeatherData!['daily']['time'];
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (c) => Container(
              height: 500,
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(30))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                        child: Container(
                            width: 50, height: 5, color: Colors.grey.shade300)),
                    const SizedBox(height: 20),
                    const Text("Weather Details",
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _wDetail(
                              Icons.water_drop,
                              "${current['relative_humidity_2m']}%",
                              "Humidity"),
                          _wDetail(Icons.air,
                              "${current['wind_speed_10m']} km/h", "Wind"),
                          _wDetail(
                              Icons.thermostat,
                              "${current['apparent_temperature']}°C",
                              "Feels Like"),
                        ]),
                    const SizedBox(height: 30),
                    const Text("7-Day Forecast",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),
                    Expanded(
                        child: ListView.builder(
                            itemCount: daily.length,
                            itemBuilder: (ctx, i) {
                              DateTime date = DateTime.parse(daily[i]);
                              return ListTile(
                                leading: Icon(
                                    _getWeatherIcon(_fullWeatherData!['daily']
                                        ['weather_code'][i]),
                                    color: Colors.blueGrey),
                                title: Text(DateFormat('EEEE').format(date)),
                                trailing: Text(
                                    "${_fullWeatherData!['daily']['temperature_2m_max'][i]}° / ${_fullWeatherData!['daily']['temperature_2m_min'][i]}°",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                              );
                            }))
                  ]),
            ));
  }

  Widget _wDetail(IconData i, String v, String l) => Column(children: [
        Icon(i, color: AppColors.primary),
        Text(v, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(l, style: const TextStyle(fontSize: 12, color: Colors.grey))
      ]);

  IconData _getWeatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny;
    if (code < 3) return Icons.wb_cloudy;
    if (code < 80) return Icons.umbrella;
    return Icons.thunderstorm;
  }

  void _openAuraAI(BuildContext ctx) {
    showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (c) => const AuraAISheet());
  }

  void _openSmartAlarmScheduler(String code, String name) {
    showModalBottomSheet(
        context: context,
        builder: (c) => StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: code)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              var members = snapshot.data!.docs
                  .where((d) => d.id != currentUser!.uid)
                  .toList();
              return Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    const Text("Wake Someone Up ⏰",
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    Expanded(
                        child: ListView.builder(
                            itemCount: members.length,
                            itemBuilder: (ctx, i) => ListTile(
                                leading: CircleAvatar(
                                    child: Text(members[i]['nickname'][0])),
                                title: Text(members[i]['nickname']),
                                trailing: const Icon(Icons.alarm_add),
                                onTap: () =>
                                    _pickTimeForAlarm(members[i], name))))
                  ]));
            }));
  }

  Future<void> _pickTimeForAlarm(DocumentSnapshot target, String myName) async {
    Navigator.pop(context);
    TimeOfDay? t =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (t != null) {
      DateTime now = DateTime.now();
      DateTime d = DateTime(now.year, now.month, now.day, t.hour, t.minute);
      if (d.isBefore(now)) d = d.add(const Duration(days: 1));
      await FirebaseFirestore.instance.collection('smart_alarms').add({
        'targetUid': target.id,
        'targetName': target['nickname'],
        'senderUid': currentUser!.uid,
        'senderName': myName,
        'triggerTime': Timestamp.fromDate(d),
        'status': 'SCHEDULED'
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Alarm Set!"), backgroundColor: Colors.green));
    }
  }

  void _openCalculator() {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => const CalculatorWidget());
  }

  void _openCalendar() {
    showModalBottomSheet(
        context: context,
        builder: (c) => SizedBox(
            height: 400,
            child: CalendarDatePicker(
                initialDate: DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
                onDateChanged: (d) {})));
  }
}

// 🧮 CALCULATOR (Responsive)
class CalculatorWidget extends StatefulWidget {
  const CalculatorWidget({super.key});
  @override
  State<CalculatorWidget> createState() => _CalculatorWidgetState();
}

class _CalculatorWidgetState extends State<CalculatorWidget> {
  String _output = "0", _operand = "";
  double _num1 = 0;
  void btn(String t) {
    setState(() {
      if (t == "C") {
        _output = "0";
        _num1 = 0;
        _operand = "";
      } else if (t == "⌫") {
        _output =
            _output.length > 1 ? _output.substring(0, _output.length - 1) : "0";
      } else if (t == "=") {
        double n2 = double.parse(_output);
        if (_operand == "+") _output = (_num1 + n2).toStringAsFixed(2);
        if (_operand == "-") _output = (_num1 - n2).toStringAsFixed(2);
        if (_operand == "*") _output = (_num1 * n2).toStringAsFixed(2);
        if (_operand == "/") _output = (_num1 / n2).toStringAsFixed(2);
        if (_output.endsWith(".00")) _output = _output.replaceAll(".00", "");
        _operand = "";
      } else if (["+", "-", "*", "/"].contains(t)) {
        _num1 = double.parse(_output);
        _operand = t;
        _output = "0";
      } else {
        _output = _output == "0" ? t : _output + t;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    double h = MediaQuery.of(context).size.height * 0.6;
    return Container(
        height: h,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        child: Column(children: [
          Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(_output,
                  style: const TextStyle(
                      fontSize: 48, fontWeight: FontWeight.bold))),
          const Divider(),
          Expanded(
              child: GridView.builder(
                  itemCount: 20,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.3),
                  itemBuilder: (c, i) {
                    String t = [
                      "C",
                      "⌫",
                      "%",
                      "/",
                      "7",
                      "8",
                      "9",
                      "*",
                      "4",
                      "5",
                      "6",
                      "-",
                      "1",
                      "2",
                      "3",
                      "+",
                      "00",
                      "0",
                      ".",
                      "="
                    ][i];
                    bool op = ["/", "*", "-", "+", "="].contains(t);
                    return ElevatedButton(
                        onPressed: () => btn(t),
                        style: ElevatedButton.styleFrom(
                            backgroundColor:
                                op ? Colors.orange : Colors.grey[100],
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        child: Text(t,
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: op ? Colors.white : Colors.black)));
                  }))
        ]));
  }
}
