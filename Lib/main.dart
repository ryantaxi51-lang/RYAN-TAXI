import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RyanTaxiApp());
}

const green = Color(0xFF43A653);
const dark = Color(0xFF191919);
const card = Color(0xFF263238);
const double pricePerKm = 7000;

final db = FirebaseFirestore.instance;

String money(double amount) {
  if (amount == amount.roundToDouble()) {
    return 'SLSH ${amount.toStringAsFixed(0)}';
  }
  return 'SLSH ${amount.toStringAsFixed(2)}';
}

class RyanTaxiApp extends StatelessWidget {
  const RyanTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RYAN TAXI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

// SPLASH SCREEN
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? splashTimer;

  @override
  void initState() {
    super.initState();

    splashTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const PhoneLoginScreen(),
        ),
      );
    });
  }

  @override
  void dispose() {
    splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SizedBox.expand(
        child: Image.asset(
          'file_0000000071348211a6686019150fff38.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Text(
                'RYAN TAXI',
                style: TextStyle(
                  color: Colors.yellow,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// PHONE LOGIN
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final phoneController = TextEditingController();
  bool loading = false;

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> continueLogin() async {
    String digits = phoneController.text.replaceAll(
      RegExp(r'[^0-9]'), '',
    );

    if (digits.startsWith('252')) {
      digits = digits.substring(3);
    }
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    if (digits.length < 8 || digits.length > 10) {
      message('Fadlan geli telefoon sax ah.');
      return;
    }

    final phone = '+252$digits';
    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerDashboard(),
              ),
              (_) => false,
            );
          } catch (e) {
            message('Gelitaanka wuu fashilmay.');
          }
        },
        verificationFailed: (e) {
          if (mounted) setState(() => loading = false);
          message(e.message ?? 'SMS lama diri karin.');
        },
        codeSent: (verificationId, resendToken) {
          if (!mounted) return;
          setState(() => loading = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OtpScreen(
                phone: phone,
                verificationId: verificationId,
              ),
            ),
          );
        },
        codeAutoRetrievalTimeout: (_) {
          if (mounted) setState(() => loading = false);
        },
      );
    } catch (e) {
      if (mounted) setState(() => loading = false);
      message('Khalad ayaa dhacay. Mar kale isku day.');
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              children: [
                const SizedBox(height: 35),
                Container(
                  width: 95,
                  height: 95,
                  decoration: BoxDecoration(
                    color: green,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.local_taxi,
                    size: 58,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 45),
                const Text(
                  'Enter your mobile number',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    prefixText: '+252 ',
                    labelText: 'Mobile number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                    ),
                    onPressed: loading ? null : continueLogin,
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('Next'),
                  ),
                ),

                // TEMPORARY DEMO BUTTON - SKIP OTP
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: green,
                      side: const BorderSide(color: green),
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomerDashboard(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('TIJAABI APP-KA'),
                  ),
                ),

                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DriverScreen(),
                          ),
                        );
                      },
                      child: const Text('Darawal'),
                    ),
                    const Text('|'),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminLoginScreen(),
                          ),
                        );
                      },
                      child: const Text('Maamule'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// OTP
class OtpScreen extends StatefulWidget {
  final String phone;
  final String verificationId;

  const OtpScreen({
    super.key,
    required this.phone,
    required this.verificationId,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final otpController = TextEditingController();
  bool loading = false;

  Future<void> verifyOtp() async {
    if (otpController.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geli 6-da lambar ee OTP-ga.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: widget.verificationId,
        smsCode: otpController.text.trim(),
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerDashboard(),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'OTP khaldan.')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification code')),
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sms, color: green, size: 70),
            const SizedBox(height: 20),
            Text('Code sent to ${widget.phone}'),
            const SizedBox(height: 25),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: '------',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : verifyOtp,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('VERIFY'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// CUSTOMER DASHBOARD
class CustomerDashboard extends StatelessWidget {
  const CustomerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RYAN TAXI'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PhoneLoginScreen(),
                  ),
                  (_) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.local_taxi,
                  color: green,
                  size: 100,
                ),
                const SizedBox(height: 20),
                const Text(
                  'RYAN TAXI',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Safar ammaan ah, adeeg degdeg ah.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 35),
                const Text(
                  'Qiimaha: SLSH 7,000 / KM',
                  style: TextStyle(
                    color: green,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TaxiSearchScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.location_on),
                    label: const Text('RAADI TAXI KUU DHOW'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// PASSENGER TAXI SEARCH
class TaxiSearchScreen extends StatelessWidget {
  const TaxiSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RAADI TAXI')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.location_on, color: green, size: 85),
              Text(
                'HARGEYSA',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 15),
              Text(
                'Nidaamka helitaanka darawalka ugu dhow '
                'weli wuxuu u baahan yahay backend-ka codsiyada safarka.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20),
              Text(
                'Qiimaha: SLSH 7,000 halkii KM',
                style: TextStyle(color: green, fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// DRIVER REGISTRATION
class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final vehicle = TextEditingController();
  final plate = TextEditingController();
  bool loading = false;

  Future<void> registerDriver() async {
    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        vehicle.text.trim().isEmpty ||
        plate.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dhammaan meelaha buuxi.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final doc = await db.collection('drivers').add({
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'vehicle': vehicle.text.trim(),
        'plate': plate.text.trim(),
        'status': 'pending',
        'online': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DriverTripScreen(
            driverId: doc.id,
            driverName: name.text.trim(),
            driverPhone: phone.text.trim(),
            vehicle: vehicle.text.trim(),
            plate: plate.text.trim(),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Diiwaangelintu way fashilantay: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget field(String label, TextEditingController controller,
      IconData icon, {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: card,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    vehicle.dispose();
    plate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.local_taxi, color: green, size: 65),
            field('Magaca oo buuxa', name, Icons.person),
            field('Telefoonka', phone, Icons.phone,
                type: TextInputType.phone),
            field('Nooca gaadhiga', vehicle, Icons.directions_car),
            field('Lambarka taarikada', plate, Icons.confirmation_number),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                ),
                onPressed: loading ? null : registerDriver,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('SUBMIT APPLICATION'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// DRIVER TRIP + GPS + FARE
class DriverTripScreen extends StatefulWidget {
  final String driverId;
  final String driverName;
  final String driverPhone;
  final String vehicle;
  final String plate;

  const DriverTripScreen({
    super.key,
    required this.driverId,
    required this.driverName,
    required this.driverPhone,
    required this.vehicle,
    required this.plate,
  });

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  StreamSubscription<Position>? gpsSubscription;
  Position? lastPosition;
  String? tripId;
  bool active = false;
  bool loading = false;
  double distanceMeters = 0;
  String status = 'Safar lama bilaabin.';

  double get distanceKm => distanceMeters / 1000;
  double get fare => distanceKm * pricePerKm;

  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      setState(() => status = 'Fadlan shid GPS-ka telefoonka.');
      await Geolocator.openLocationSettings();
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() => status = 'Oggolaanshaha GPS-ka waa loo baahan yahay.');
      return false;
    }

    return true;
  }

  Future<void> startTrip() async {
    if (loading || active) return;

    setState(() => loading = true);

    try {
      final allowed = await checkPermission();
      if (!allowed) return;

      final start = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 20),
        ),
      );

      final trip = await db.collection('trips').add({
        'driverId': widget.driverId,
        'driverName': widget.driverName,
        'driverPhone': widget.driverPhone,
        'vehicle': widget.vehicle,
        'plate': widget.plate,
        'startLatitude': start.latitude,
        'startLongitude': start.longitude,
        'distanceKm': 0,
        'pricePerKm': pricePerKm,
        'status': 'ongoing',
        'startTime': FieldValue.serverTimestamp(),
      });

      tripId = trip.id;
      lastPosition = start;
      distanceMeters = 0;
      active = true;

      gpsSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 5,
        ),
      ).listen((Position position) {
        if (!active || lastPosition == null) return;

        if (position.accuracy > 35) return;

        final step = Geolocator.distanceBetween(
          lastPosition!.latitude,
          lastPosition!.longitude,
          position.latitude,
          position.longitude,
        );

        if (step >= 5 && step <= 500) {
          distanceMeters += step;
          lastPosition = position;

          if (mounted) setState(() {});
        }
      });

      setState(() {
        status = 'Safarku wuu socdaa. GPS-ku wuu cabbirayaa.';
      });
    } catch (e) {
      setState(() {
        status = 'Safarka lama bilaabi karin: $e';
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> endTrip() async {
    if (!active || tripId == null || loading) return;

    setState(() => loading = true);

    try {
      await gpsSubscription?.cancel();
      gpsSubscription = null;
      active = false;

      final end = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 20),
        ),
      );

      if (lastPosition != null && end.accuracy <= 35) {
        final finalStep = Geolocator.distanceBetween(
          lastPosition!.latitude,
          lastPosition!.longitude,
          end.latitude,
          end.longitude,
        );

        if (finalStep >= 5 && finalStep <= 500) {
          distanceMeters += finalStep;
        }
      }

      final finalKm = distanceKm;
      final finalFare = fare;

      await db.collection('trips').doc(tripId).update({
        'endLatitude': end.latitude,
        'endLongitude': end.longitude,
        'distanceMeters': distanceMeters,
        'distanceKm': finalKm,
        'pricePerKm': pricePerKm,
        'fareSLSH': finalFare,
        'status': 'completed',
        'endTime': FieldValue.serverTimestamp(),
      });

      setState(() {
        status = 'Safarku wuu dhammaaday.';
      });

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('SAFARKU WUU DHAMMAADAY'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Masaafada: ${finalKm.toStringAsFixed(2)} KM'),
              const SizedBox(height: 10),
              Text(
                'Lacagta: ${money(finalFare)}',
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 10),
              const Text('Qiimaha: SLSH 7,000 / KM'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HAGAAG'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() {
        status = 'Kaydinta safarka way fashilantay: $e';
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    gpsSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RYAN TAXI - DARAWAL'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(
                Icons.local_taxi,
                size: 75,
                color: green,
              ),
              const SizedBox(height: 10),
              Text(
                widget.driverName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('${widget.vehicle} - ${widget.plate}'),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    const Text('MASAAFADA SAFARKA'),
                    const SizedBox(height: 10),
                    Text(
                      '${distanceKm.toStringAsFixed(2)} KM',
                      style: const TextStyle(
                        fontSize: 35,
                        color: green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(color: Colors.white24),
                    const Text('LACAGTA SAFARKA'),
                    const SizedBox(height: 8),
                    Text(
                      money(fare),
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text('SLSH 7,000 halkii KM'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                status,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: loading || active ? null : startTrip,
                  icon: const Icon(Icons.play_arrow),
                  label: loading && !active
                      ? const CircularProgressIndicator()
                      : const Text('BILAAB SAFAR'),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: loading || !active ? null : endTrip,
                  icon: const Icon(Icons.stop),
                  label: loading && active
                      ? const CircularProgressIndicator()
                      : const Text('DHAMMAAD SAFAR'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ADMIN PLACEHOLDER
class AdminLoginScreen extends StatelessWidget {
  const AdminLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Login')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(25),
          child: Text(
            'ADMIN ACCESS\n\n'
            'Maamulka iyo oggolaanshaha darawallada '
            'weli waa in si ammaan ah loo dhisaa.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 19),
          ),
        ),
      ),
    );
  }
}
