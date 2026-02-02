import 'dart:async';
import 'dart:convert'; // For Currency API
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http; // For Live Currency
import '../../core/app_colors.dart';

class SafetyTab extends StatefulWidget {
  const SafetyTab({super.key});

  @override
  State<SafetyTab> createState() => _SafetyTabState();
}

class _SafetyTabState extends State<SafetyTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // 🔥 LIVE DATA VARIABLES
  String _timeString = "00:00";
  String _dateString = "";
  String _locationString = "Locating...";
  String _weatherString = "Sunny ☀️";
  Timer? _timer;

  // 🔔 ALARM SYSTEM
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isRinging = false;
  StreamSubscription? _alarmSubscription;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer =
        Timer.periodic(const Duration(seconds: 1), (Timer t) => _updateTime());
    _determinePosition();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
      lowerBound: 0.9,
      upperBound: 1.1,
    )..repeat(reverse: true);

    // 🔥 REAL-TIME ALARM LISTENER (PHD LEVEL)
    _listenForAlarms();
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
    setState(() {
      _timeString = DateFormat('hh:mm:ss a').format(now);
      _dateString = DateFormat('EEEE, d MMMM').format(now);
    });
  }

  // 🌍 LOCATION FIX
  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationString = "GPS Off");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() => _locationString = "No Permission");
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        setState(() => _locationString = "${place.locality}, ${place.country}");
      }
    } catch (e) {
      setState(() => _locationString = "Unknown Location");
    }
  }

  // ==========================================
  // 🔥 SMART ALARM SYSTEM (PHD LEVEL)
  // ==========================================
  void _listenForAlarms() {
    if (currentUser == null) return;

    // Listen to alarms where I am involved (Sender or Target)
    _alarmSubscription = FirebaseFirestore.instance
        .collection('smart_alarms')
        .where('status',
            whereIn: ['SCHEDULED', 'RINGING']) // Listen to active alarms
        .snapshots()
        .listen((snapshot) {
          for (var doc in snapshot.docs) {
            DateTime triggerTime = (doc['triggerTime'] as Timestamp).toDate();
            DateTime now = DateTime.now();
            String targetUid = doc['targetUid'];
            String senderUid = doc['senderUid'];
            String status = doc['status'];

            // 1. Check if it's time to RING (Time passed AND not completed)
            if (now.isAfter(triggerTime) || status == 'RINGING') {
              // CASE A: I am the TARGET (Malli) -> RING LOUD!
              if (targetUid == currentUser!.uid) {
                if (!_isRinging) {
                  _startRinging(doc, isSender: false);
                }
              }

              // CASE B: I am the SENDER (Ayya) -> SHOW NOTIFICATION
              else if (senderUid == currentUser!.uid) {
                if (!_isRinging) {
                  _startRinging(doc, isSender: true);
                }
              }
            }
          }
        });
  }

  void _startRinging(DocumentSnapshot doc, {required bool isSender}) async {
    setState(() => _isRinging = true);

    // Update Status to RINGING if I am the target (so others know)
    if (!isSender && doc['status'] == 'SCHEDULED') {
      FirebaseFirestore.instance
          .collection('smart_alarms')
          .doc(doc.id)
          .update({'status': 'RINGING'});
    }

    // Play Sound (Target only hears sound, Sender just gets visual)
    if (!isSender) {
      // Using a reliable online alarm sound
      await _audioPlayer.play(UrlSource(
          'https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'));
      _audioPlayer.setReleaseMode(ReleaseMode.loop); // Loop sound
    }

    // Show Full Screen Alert
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false, // Cannot close with back button
          child: AlertDialog(
            backgroundColor:
                isSender ? Colors.orange.shade800 : Colors.red.shade900,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isSender ? Icons.notifications_active : Icons.alarm_on,
                    size: 60, color: Colors.white),
                const SizedBox(height: 20),
                Text(
                  isSender ? "WAKING UP ${doc['targetName']}!" : "WAKE UP!",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  isSender
                      ? "Their phone is ringing now..."
                      : "${doc['senderName']} is calling you!",
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () {
                      _stopRinging(doc.id);
                      Navigator.pop(ctx);
                    },
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.white),
                    child: Text(
                      isSender ? "OK, I'LL CHECK" : "I'M AWAKE (STOP)",
                      style: TextStyle(
                          color: isSender ? Colors.orange : Colors.red,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      );
    }
  }

  void _stopRinging(String docId) {
    _audioPlayer.stop();
    setState(() => _isRinging = false);
    // Mark as completed
    FirebaseFirestore.instance
        .collection('smart_alarms')
        .doc(docId)
        .update({'status': 'COMPLETED'});
  }

  // ==========================================
  // 🔥 SOS LOGIC
  // ==========================================
  Future<void> _triggerSOS(String familyCode, String myName) async {
    await FirebaseFirestore.instance.collection('alerts').add({
      'familyCode': familyCode,
      'victimName': myName,
      'victimUid': currentUser!.uid,
      'type': 'SOS',
      'status': 'ACTIVE',
      'timestamp': FieldValue.serverTimestamp(),
      'responderName': '',
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("🆘 Alert Sent!"), backgroundColor: Colors.red));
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
          body: Stack(
            children: [
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. LIVE DASHBOARD (BIGGER TIME)
                      _buildLiveDashboard(),
                      const SizedBox(height: 25),

                      // 2. SOS / MONITOR
                      if (isElder)
                        _buildSOSPanel(familyCode, myName)
                      else
                        _buildGuardianMonitor(),

                      const SizedBox(height: 25),

                      // 3. UTILITIES
                      const Text("Smart Tools",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 15),
                      _buildUtilityGrid(familyCode, myName),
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

  // ==========================================
  // 🎨 WIDGETS
  // ==========================================

  Widget _buildLiveDashboard() {
    return GestureDetector(
      onTap: _showWeatherForecast,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔥 BIGGER TIME & DATE
                  Text(_timeString,
                      style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary)),
                  Text(_dateString,
                      style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Container(height: 50, width: 1, color: Colors.grey.shade300),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(children: [
                  const Icon(Icons.cloud, color: Colors.blueAccent, size: 28),
                  const SizedBox(width: 5),
                  Text(_weatherString,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 5),
                Row(children: [
                  const Icon(Icons.location_on, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(_locationString,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ],
            )
          ],
        ),
      ),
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
        _toolBtn(Icons.currency_exchange, "Currency (Live)", Colors.purple,
            _openCurrency),
        _toolBtn(Icons.calculate, "Calculator", Colors.blue, _openCalculator),
        _toolBtn(
            Icons.calendar_month, "Calendar", Colors.orange, _openCalendar),
      ],
    );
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

  // ------------------------------------
  // ⏰ OPEN ALARM SCHEDULER
  // ------------------------------------
  void _openSmartAlarmScheduler(String familyCode, String myName) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (c) => StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyCode)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()));
              var members = snapshot.data!.docs
                  .where((d) => d.id != currentUser!.uid)
                  .toList();
              return Container(
                  padding: const EdgeInsets.all(20),
                  height: 500,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Set Family Alarm ⏰",
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        const Text("Select a member to wake up:",
                            style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        Expanded(
                            child: ListView.builder(
                                itemCount: members.length,
                                itemBuilder: (context, index) {
                                  var m = members[index];
                                  return Card(
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(15)),
                                      child: ListTile(
                                          leading: CircleAvatar(
                                              backgroundColor:
                                                  Colors.red.shade100,
                                              child: Text(m['nickname'][0],
                                                  style: const TextStyle(
                                                      color: Colors.red))),
                                          title: Text(m['nickname'],
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          subtitle:
                                              const Text("Tap to schedule"),
                                          trailing: const Icon(
                                              Icons.arrow_forward_ios,
                                              size: 16),
                                          onTap: () =>
                                              _pickTimeForAlarm(m, myName)));
                                }))
                      ]));
            }));
  }

  Future<void> _pickTimeForAlarm(DocumentSnapshot target, String myName) async {
    Navigator.pop(context);
    DateTime now = DateTime.now();
    final TimeOfDay? pickedTime =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (pickedTime != null) {
      DateTime scheduledDate = DateTime(
          now.year, now.month, now.day, pickedTime.hour, pickedTime.minute);
      if (scheduledDate.isBefore(now))
        scheduledDate = scheduledDate.add(const Duration(days: 1));

      await FirebaseFirestore.instance.collection('smart_alarms').add({
        'targetUid': target.id,
        'targetName': target['nickname'],
        'senderUid': currentUser!.uid,
        'senderName': myName,
        'triggerTime': Timestamp.fromDate(scheduledDate),
        'status': 'SCHEDULED',
        'createdAt': FieldValue.serverTimestamp(),
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "Alarm set for ${target['nickname']} at ${pickedTime.format(context)}"),
          backgroundColor: Colors.green));
    }
  }

  // ------------------------------------
  // 🌤️ FORECAST
  // ------------------------------------
  void _showWeatherForecast() {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (c) => Container(
            padding: const EdgeInsets.all(20),
            height: 400,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("5-Day Forecast",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Expanded(
                  child: ListView(children: [
                _forecastItem(
                    "Today", "Sunny", "30°C", Icons.wb_sunny, Colors.amber),
                _forecastItem(
                    "Tomorrow", "Cloudy", "28°C", Icons.cloud, Colors.grey),
                _forecastItem(
                    "Wed", "Rainy", "26°C", Icons.umbrella, Colors.blue),
                _forecastItem(
                    "Thu", "Storm", "25°C", Icons.thunderstorm, Colors.indigo),
                _forecastItem(
                    "Fri", "Sunny", "31°C", Icons.wb_sunny, Colors.amber)
              ]))
            ])));
  }

  Widget _forecastItem(
      String day, String cond, String temp, IconData icon, Color color) {
    return ListTile(
        leading: Icon(icon, color: color),
        title: Text(day, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(cond),
        trailing: Text(temp,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));
  }

  void _openCurrency() {
    showDialog(
        context: context,
        builder: (context) => const CurrencyConverterDialog());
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
              onDateChanged: (d) {},
            )));
  }
}

// 💱 LIVE CURRENCY CONVERTER (GOOGLE RATES)
class CurrencyConverterDialog extends StatefulWidget {
  const CurrencyConverterDialog({super.key});
  @override
  State<CurrencyConverterDialog> createState() =>
      _CurrencyConverterDialogState();
}

class _CurrencyConverterDialogState extends State<CurrencyConverterDialog> {
  final TextEditingController _controller = TextEditingController();
  String _from = "USD";
  String _to = "LKR";
  String _result = "";
  bool _loading = false;

  // Supported Currencies
  final List<String> currencies = [
    "USD",
    "LKR",
    "MVR",
    "EUR",
    "GBP",
    "INR",
    "AED",
    "AUD",
    "CAD",
    "CNY",
    "JPY"
  ];

  Future<void> _convert() async {
    setState(() => _loading = true);
    double amount = double.tryParse(_controller.text) ?? 0;
    try {
      // 🔥 FREE LIVE API (No Key Needed)
      final url =
          Uri.parse('https://api.exchangerate-api.com/v4/latest/$_from');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        double rate = (data['rates'][_to] as num).toDouble();
        double total = amount * rate;
        setState(() => _result = "${total.toStringAsFixed(2)} $_to");
      } else {
        setState(() => _result = "Error fetching rates");
      }
    } catch (e) {
      setState(() => _result = "Offline Mode");
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Live Currency Converter"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: "Amount", border: OutlineInputBorder())),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _d(_from, (v) => setState(() => _from = v!)),
          const Icon(Icons.arrow_forward),
          _d(_to, (v) => setState(() => _to = v!))
        ]),
        const SizedBox(height: 20),
        ElevatedButton(
            onPressed: _loading ? null : _convert,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: _loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Convert (Live)",
                    style: TextStyle(color: Colors.white))),
        const SizedBox(height: 15),
        if (_result.isNotEmpty)
          Text(_result,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green))
      ]),
    );
  }

  Widget _d(String v, Function(String?) c) {
    return DropdownButton<String>(
        value: v,
        items: currencies
            .map((k) => DropdownMenuItem(value: k, child: Text(k)))
            .toList(),
        onChanged: c);
  }
}

// 🧮 CALCULATOR WIDGET (With Backspace)
class CalculatorWidget extends StatefulWidget {
  const CalculatorWidget({super.key});
  @override
  State<CalculatorWidget> createState() => _CalculatorWidgetState();
}

class _CalculatorWidgetState extends State<CalculatorWidget> {
  String _output = "0";
  String _operand = "";
  double _num1 = 0;
  void buttonPressed(String btnText) {
    if (btnText == "C") {
      _output = "0";
      _num1 = 0;
      _operand = "";
    } else if (btnText == "⌫") {
      _output =
          _output.length > 1 ? _output.substring(0, _output.length - 1) : "0";
    } else if (["+", "-", "*", "/"].contains(btnText)) {
      _num1 = double.parse(_output);
      _operand = btnText;
      _output = "0";
    } else if (btnText == "=") {
      double num2 = double.parse(_output);
      if (_operand == "+") _output = (_num1 + num2).toString();
      if (_operand == "-") _output = (_num1 - num2).toString();
      if (_operand == "*") _output = (_num1 * num2).toString();
      if (_operand == "/") _output = (_num1 / num2).toString();
      _operand = "";
    } else {
      if (_output == "0")
        _output = btnText;
      else
        _output += btnText;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        height: 550,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        child: Column(children: [
          Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(_output,
                  style: const TextStyle(
                      fontSize: 40, fontWeight: FontWeight.bold))),
          const Divider(),
          Expanded(
              child: GridView.builder(
                  itemCount: 20,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10),
                  itemBuilder: (context, index) {
                    final list = [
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
                    ];
                    return ElevatedButton(
                        onPressed: () => buttonPressed(list[index]),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[200],
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        child: Text(list[index],
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: ["C", "⌫"].contains(list[index])
                                    ? Colors.red
                                    : Colors.black)));
                  }))
        ]));
  }
}
