
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RyanTaxiApp());
}

const green = Color(0xFF43A653);
const dark = Color(0xFF191919);
const card = Color(0xFF263238);

const adminUid = 'hXMwa0PlTSZ5Bea29qacQHRBdMc2';
const adminEmail = 'ryanadmin@ryantaxi.app';
const adminUsername = 'ryanadmin';

const double farePerKm = 7000;

// Xarunta Hargeysa
const LatLng hargeisaCenter = LatLng(9.5624, 44.0770);

final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;
final rtdb = FirebaseDatabase.instance;

String money(num amount) => 'SLSH ${amount.toStringAsFixed(0)}';

String normalizeDriverPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('252')) digits = digits.substring(3);
  if (digits.startsWith('0')) digits = digits.substring(1);
  return '+252$digits';
}

String driverAuthEmail(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  return 'driver$digits@ryantaxi.app';
}

String generateDriverPassword() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%';
  final random = math.Random.secure();
  return List.generate(16, (_) => chars[random.nextInt(chars.length)]).join();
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

// SPLASH
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      );
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SizedBox.expand(
        child: Image.asset(
          '20261122_222229.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Center(
            child: Text(
              'RYAN TAXI',
              style: TextStyle(
                color: Colors.yellow,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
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
      RegExp(r'[^0-9]'),
      '',
    );

    if (digits.startsWith('252')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);

    if (digits.length < 8 || digits.length > 10) {
      message('Fadlan geli telefoon sax ah.');
      return;
    }

    final phone = '+252$digits';
    setState(() => loading = true);

    try {
      await auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          try {
            await auth.signInWithCredential(credential);
            await savePassenger(phone);
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerDashboard(),
              ),
              (_) => false,
            );
          } catch (e) {
            message('Gelitaanka wuu fashilmay: $e');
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
      message('Khalad ayaa dhacay: $e');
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
                const Icon(Icons.local_taxi, size: 90, color: green),
                const SizedBox(height: 35),
                const Text(
                  'Enter your mobile number',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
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
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: loading ? null : continueLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                    ),
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('NEXT'),
                  ),
                ),
                if (kDebugMode) ...[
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
                ],
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DriverLoginScreen(),
                        ),
                      ),
                      child: const Text('Darawal - Gal'),
                    ),
                    const Text('|'),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminLoginScreen(),
                        ),
                      ),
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

Future<void> savePassenger(String phone) async {
  final user = auth.currentUser;
  if (user == null) return;

  await db.collection('passengers').doc(user.uid).set({
    'uid': user.uid,
    'phone': phone,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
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
  final controller = TextEditingController();
  bool loading = false;

  Future<void> verify() async {
    if (controller.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geli 6-da lambar ee OTP-ga.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: widget.verificationId,
        smsCode: controller.text.trim(),
      );

      await auth.signInWithCredential(credential);
      await savePassenger(widget.phone);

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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Khalad: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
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
            Text('Code sent to ${widget.phone}'),
            const SizedBox(height: 25),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: '------',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : verify,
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

// CUSTOMER MAP
class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  final MapController mapController = MapController();

  StreamSubscription<DatabaseEvent>? driverSubscription;
  final Map<String, Map<String, dynamic>> onlineDrivers = {};

  LatLng? passengerLocation;
  LatLng? destinationLocation;
  bool locating = false;
  bool searching = false;
  String? nearestDriverId;

  @override
  void initState() {
    super.initState();
    listenToDrivers();
    getPassengerLocation();
  }

  void listenToDrivers() {
    driverSubscription =
        rtdb.ref('onlineDrivers').onValue.listen((event) {
      final result = <String, Map<String, dynamic>>{};

      if (event.snapshot.value is Map) {
        final raw = Map<dynamic, dynamic>.from(
          event.snapshot.value as Map,
        );

        for (final entry in raw.entries) {
          if (entry.value is Map) {
            final value = Map<String, dynamic>.from(
              entry.value as Map,
            );

            final lat = value['latitude'];
            final lng = value['longitude'];

            if (lat is num && lng is num) {
              result[entry.key.toString()] = value;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          onlineDrivers
            ..clear()
            ..addAll(result);
        });
      }
    }, onError: (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('GPS-ka darawallada: $error')),
        );
      }
    });
  }

  Future<void> getPassengerLocation() async {
    if (mounted) setState(() => locating = true);

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Daar GPS-ka telefoonka.');
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Oggolaanshaha GPS-ka lama helin.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        passengerLocation = LatLng(
          position.latitude,
          position.longitude,
        );
      });

      mapController.move(passengerLocation!, 15);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Goobtaada: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> searchNearestDriver() async {
    if (searching) return;
    if (passengerLocation == null) await getPassengerLocation();
    if (passengerLocation == null) return;

    if (destinationLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Khariidadda taabo meesha aad u socoto.')),
      );
      return;
    }

    if (onlineDrivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hadda ma jiro darawal ONLINE ah.')),
      );
      return;
    }

    setState(() => searching = true);
    try {
      String? nearestId;
      double shortestDistance = double.infinity;
      for (final entry in onlineDrivers.entries) {
        final lat = (entry.value['latitude'] as num).toDouble();
        final lng = (entry.value['longitude'] as num).toDouble();
        final distance = Geolocator.distanceBetween(
          passengerLocation!.latitude,
          passengerLocation!.longitude,
          lat,
          lng,
        );
        if (distance < shortestDistance) {
          shortestDistance = distance;
          nearestId = entry.key;
        }
      }

      if (nearestId == null) throw Exception('Darawal lama helin.');
      final passenger = auth.currentUser;
      if (passenger == null) throw Exception('Fadlan marka hore gal.');

      final existingTrips = await db.collection('trips')
          .where('passengerUid', isEqualTo: passenger.uid)
          .get();
      final hasActiveTrip = existingTrips.docs.any((doc) =>
          ['requested', 'accepted', 'ongoing'].contains(doc.data()['status']));
      if (hasActiveTrip) {
        throw Exception('Waxaad hore u leedahay dalab ama safar socda.');
      }

      final passengerDoc = await db.collection('passengers').doc(passenger.uid).get();
      final passengerPhone = passengerDoc.data()?['phone']?.toString() ?? '';

      final driverDoc = await db.collection('drivers').doc(nearestId).get();
      final driverData = driverDoc.data();
      if (!driverDoc.exists || driverData == null ||
          driverData['status'] != 'approved' || driverData['online'] != true) {
        throw Exception('Darawalkii waa offline noqday. Mar kale isku day.');
      }
      final driverName = driverData['name']?.toString() ?? 'Darawal';

      final trip = await db.collection('trips').add({
        'passengerUid': passenger.uid,
        'passengerPhone': passengerPhone,
        'driverId': nearestId,
        'driverName': driverName,
        'pickupLatitude': passengerLocation!.latitude,
        'pickupLongitude': passengerLocation!.longitude,
        'destinationLatitude': destinationLocation!.latitude,
        'destinationLongitude': destinationLocation!.longitude,
        'status': 'requested',
        'requestedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        nearestDriverId = nearestId;
        searching = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dalabka taxi-ga waa la diray. Darawal: $driverName. Lambarka dalabka: ${trip.id.substring(0, 6)}')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => searching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dalabka wuu fashilmay: $e')),
        );
      }
    }
  }

  List<Marker> buildMarkers() {
    final markers = <Marker>[];

    if (passengerLocation != null) {
      markers.add(
        Marker(
          point: passengerLocation!,
          width: 48,
          height: 48,
          child: const Icon(
            Icons.person_pin_circle,
            color: Colors.blue,
            size: 44,
          ),
        ),
      );
    }

    if (destinationLocation != null) {
      markers.add(
        Marker(
          point: destinationLocation!,
          width: 52,
          height: 52,
          child: const Icon(Icons.flag, color: Colors.red, size: 42),
        ),
      );
    }

    for (final entry in onlineDrivers.entries) {
      final data = entry.value;
      final lat = (data['latitude'] as num).toDouble();
      final lng = (data['longitude'] as num).toDouble();

      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 55,
          height: 55,
          child: const Icon(
            Icons.local_taxi,
            color: Colors.yellow,
            size: 38,
          ),
        ),
      );
    }

    return markers;
  }

  Future<void> logout() async {
    await auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      (_) => false,
    );
  }

  @override
  void dispose() {
    driverSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phoneLabel = auth.currentUser?.phoneNumber ?? 'Macmiil qiimo leh';
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: hargeisaCenter,
              initialZoom: 13,
              minZoom: 10,
              maxZoom: 18,
              onTap: (tapPosition, point) {
                setState(() => destinationLocation = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.ryantaxi.ryan_taxi',
              ),
              MarkerLayer(markers: buildMarkers()),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),

          // Passenger welcome header
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xF21A1A1A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, 5)),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.local_taxi, color: Colors.amber, size: 29),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'RYAN TAXI',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.1),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Ku soo dhawoow • $phoneLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ogeysiisyada',
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            backgroundColor: card,
                            title: const Text('Ogeysiisyada RYAN TAXI'),
                            content: const SizedBox(
                              width: 320,
                              child: SingleChildScrollView(child: NoticeFeed()),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('XIR'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.notifications_none, color: Colors.white),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Menu',
                      color: card,
                      onSelected: (value) {
                        if (value == 'logout') logout();
                        if (value == 'location' && !locating) getPassengerLocation();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'location', child: ListTile(
                          dense: true,
                          leading: Icon(Icons.my_location),
                          title: Text('Cusboonaysii goobta'),
                        )),
                        PopupMenuItem(value: 'logout', child: ListTile(
                          dense: true,
                          leading: Icon(Icons.logout),
                          title: Text('Ka bax'),
                        )),
                      ],
                      icon: const Icon(Icons.menu, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Floating current-location control
          Positioned(
            right: 16,
            bottom: 340,
            child: Material(
              color: Colors.black87,
              shape: const CircleBorder(),
              elevation: 5,
              child: IconButton(
                tooltip: 'Goobtayda',
                onPressed: locating ? null : getPassengerLocation,
                icon: locating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location, color: Colors.white),
              ),
            ),
          ),

          // Booking panel
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                decoration: BoxDecoration(
                  color: const Color(0xF21A1A1A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12),
                  boxShadow: const [
                    BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 6)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.amber, size: 20),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Xaggee ayaan kuu dirnaa taxi-ga?',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: green.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${onlineDrivers.length} ONLINE',
                            style: const TextStyle(color: Colors.lightGreenAccent, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (destinationLocation == null)
                      const Text(
                        'Khariidadda taabo meesha aad u socoto si calan cas uga muuqdo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      )
                    else
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.flag, color: Colors.redAccent, size: 17),
                          SizedBox(width: 6),
                          Text('Meesha aad u socoto waa la doortay', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    const SizedBox(height: 10),
                    if (auth.currentUser != null)
                      PassengerTripStatus(passengerId: auth.currentUser!.uid)
                    else
                      const Text(
                        'Si aad taxi u dalbato, marka hore ku gal lambarkaaga.',
                        style: TextStyle(color: Colors.white70),
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: searching ? null : searchNearestDriver,
                        icon: searching
                            ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.local_taxi, size: 23),
                        label: Text(
                          searching ? 'DALABKA DIRAYA...' : 'DALBO TAXI',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.5),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: green.withValues(alpha: 0.55),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PassengerTripStatus extends StatelessWidget {
  final String passengerId;
  const PassengerTripStatus({super.key, required this.passengerId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('trips')
          .where('passengerUid', isEqualTo: passengerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Xaaladda safarka lama akhrin karo: ${snapshot.error}');
        }
        final docs = [...(snapshot.data?.docs ?? [])];
        if (docs.isEmpty) return const SizedBox.shrink();
        docs.sort((a, b) {
          final at = a.data()['requestedAt'];
          final bt = b.data()['requestedAt'];
          final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
          final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
          return bm.compareTo(am);
        });
        final trip = docs.first.data();
        final status = trip['status']?.toString() ?? 'requested';
        final label = switch (status) {
          'requested' => 'Dalabkaaga waa la diray; darawalka ayaa jawaabaya.',
          'accepted' => 'Darawalku wuu aqbalay. Sug inta uu kuu imanayo.',
          'rejected' => 'Darawalku wuu diiday dalabka. Mar kale dalbo.',
          'ongoing' => 'Safarkaagu wuu socdaa.',
          'completed' => 'Safarkaagu wuu dhammaaday.',
          _ => 'Xaaladda safarka: $status',
        };
        final pointsBalance = docs
            .where((d) => d.data()['status'] == 'completed')
            .fold<double>(0, (sum, d) =>
                sum + ((d.data()['pointsEarned'] as num?)?.toDouble() ?? 0));
        return Card(
          color: card,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, textAlign: TextAlign.center),
                if (status == 'completed') ...[
                  const Divider(),
                  Text('Masaafada: ${(((trip['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2)} KM'),
                  Text('Lacagta safarka: ${money((trip['fareSLSH'] as num?) ?? 0)}'),
                  Text('Dhibcaha safarkan: ${((trip['pointsEarned'] as num?) ?? 0).toStringAsFixed(2)}'),
                ],
                const SizedBox(height: 6),
                Text('Wadarta dhibcahaaga: ${pointsBalance.toStringAsFixed(2)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: green)),
              ],
            ),
          ),
        );
      },
    );
  }
}

// DRIVER LOGIN - accounts are created by the admin
class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});
  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final phone = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool hidePassword = true;

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> login() async {
    final normalizedPhone = normalizeDriverPhone(phone.text);
    final digits = normalizedPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 11 || digits.length > 13 || password.text.isEmpty) {
      message('Geli telefoon sax ah iyo password-ka.');
      return;
    }
    setState(() => loading = true);
    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: driverAuthEmail(normalizedPhone),
        password: password.text,
      );
      final user = credential.user;
      if (user == null) throw Exception('Akoonka lama helin.');
      final profile = await db.collection('drivers').doc(user.uid).get();
      if (!profile.exists) {
        await auth.signOut();
        throw Exception('Akoon darawal oo la diiwaangeliyey lama helin.');
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => DriverPendingScreen(driverId: user.uid)),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Telefoon ama password khaldan.');
    } catch (e) {
      message('Gelitaanka wuu fashilmay: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Darawal - Gelitaan')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.local_taxi, color: green, size: 75),
                const SizedBox(height: 24),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Telefoonka',
                    prefixIcon: Icon(Icons.phone),
                    prefixText: '+252 ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Password-ka maamulka ku siiyey',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => hidePassword = !hidePassword),
                      icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: loading ? null : login,
                    style: ElevatedButton.styleFrom(backgroundColor: green),
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('GAL DARAWAL'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
 
// DRIVER PENDING / APPROVAL STATUS
class DriverPendingScreen extends StatelessWidget {
  final String driverId;

  const DriverPendingScreen({
    super.key,
    required this.driverId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: rtdb.ref('driverStatus/$driverId').onValue,
      builder: (context, snapshot) {
        final status = snapshot.data?.snapshot.value?.toString() ?? 'pending';

        if (status == 'approved') {
          return DriverHomeScreen(driverId: driverId);
        }

        if (status == 'rejected' || status == 'suspended') {
          return Scaffold(
            appBar: AppBar(title: const Text('RYAN TAXI - DARAWAL')),
            body: Center(
              child: Text(
                status == 'rejected'
                    ? 'Codsigaaga waa la diiday. La xiriir maamulka.'
                    : 'Akoonka darawalnimada waa la hakiyey.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('RYAN TAXI - DARAWAL')),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hourglass_top, color: Colors.orange, size: 80),
                  SizedBox(height: 20),
                  Text(
                    'CODSIGAAGA WAA LA HELAY',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Admin-ka ayaa hubinaya xogtaada. '
                    'Ma bilaabi kartid safar ilaa codsigaaga la ansixiyo.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// DRIVER ONLINE / OFFLINE + GPS
class DriverHomeScreen extends StatefulWidget {
  final String driverId;

  const DriverHomeScreen({
    super.key,
    required this.driverId,
  });

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen>
    with WidgetsBindingObserver {
  bool online = false;
  bool loading = false;
  StreamSubscription<Position>? positionSubscription;

  DatabaseReference get locationRef =>
      rtdb.ref('onlineDrivers/${widget.driverId}');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Nooca koowaad: marka app-ku gadaal galo, darawalka OFFLINE ayuu noqonayaa.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      goOffline();
    }
  }

  Future<bool> checkLocationPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      showMessage('Fadlan daar GPS-ka telefoonka.');
      return false;
    }

    LocationPermission permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      showMessage('App-ka u oggolow inuu isticmaalo Location.');
      return false;
    }

    return true;
  }

  void showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> goOnline() async {
    if (loading) return;

    setState(() => loading = true);
    String stage = 'hubinta oggolaanshaha';

    try {
      final statusSnapshot = await rtdb
          .ref('driverStatus/${widget.driverId}')
          .get()
          .timeout(const Duration(seconds: 12));

      if (statusSnapshot.value?.toString() != 'approved') {
        throw Exception('Akoonka darawalka weli lama ansixin. La xiriir maamulka.');
      }

      stage = 'hubinta GPS-ka';
      if (!await checkLocationPermission()) return;

      stage = 'helitaanka goobta GPS-ka';
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      ).timeout(const Duration(seconds: 18));

      stage = 'diyaarinta GPS-ka';
      await locationRef.onDisconnect().remove()
          .timeout(const Duration(seconds: 12));

      stage = 'dirista goobtaada';
      await locationRef.set({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'updatedAt': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 15));

      stage = 'cusboonaysiinta xaaladda darawalka';
      await db.collection('drivers').doc(widget.driverId).update({
        'online': true,
      }).timeout(const Duration(seconds: 15));

      await positionSubscription?.cancel();
      positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen((position) async {
        if (!online && !loading) return;
        try {
          await locationRef.update({
            'latitude': position.latitude,
            'longitude': position.longitude,
            'updatedAt': ServerValue.timestamp,
          }).timeout(const Duration(seconds: 10));
        } catch (_) {}
      });

      if (mounted) setState(() => online = true);
      showMessage('Waxaad hadda tahay ONLINE.');
    } catch (e) {
      // Ka saar goobta la qoray haddii hawsha kale fashilanto.
      try {
        await locationRef.remove().timeout(const Duration(seconds: 8));
      } catch (_) {}
      try {
        await db.collection('drivers').doc(widget.driverId).update({
          'online': false,
        }).timeout(const Duration(seconds: 8));
      } catch (_) {}

      showMessage('ONLINE wuu fashilmay intii lagu jiray $stage: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> goOffline() async {
    await positionSubscription?.cancel();
    positionSubscription = null;

    try {
      await locationRef.remove();
      await db.collection('drivers').doc(widget.driverId).update({
        'online': false,
      });
    } catch (_) {}

    if (mounted) setState(() => online = false);
  }

  Future<void> logout() async {
    await goOffline();
    await auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      (_) => false,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    positionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RYAN TAXI - DARAWAL'),
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Ka bax',
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              '20261123_114819.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: const Color.fromRGBO(0, 0, 0, 0.58),
            ),
          ),
          SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: card.withOpacity(0.94),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          color: green.withOpacity(0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_taxi_rounded,
                          color: green,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'DARAWALKA RYAN TAXI',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Ku shaqee si ammaan ah, kuna hel safarro kuu dhow.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: card.withOpacity(0.96),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: online ? green : Colors.orange,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                        color: online ? green : Colors.orange,
                        size: 34,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'XAALADDAADA',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              online ? 'ONLINE' : 'OFFLINE',
                              style: TextStyle(
                                color: online ? green : Colors.orange,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: (online ? green : Colors.orange)
                              .withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          online ? 'DIYAAR' : 'HAWLGAB',
                          style: TextStyle(
                            color: online ? green : Colors.orange,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton.icon(
                    onPressed: loading
                        ? null
                        : online
                            ? goOffline
                            : goOnline,
                    icon: loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            online
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                          ),
                    label: Text(
                      loading
                          ? 'FADLAN SUG...'
                          : online
                              ? 'OFFLINE NOQO'
                              : 'ONLINE NOQO',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: online ? Colors.red.shade700 : green,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                DriverDailySummary(driverId: widget.driverId),
                const SizedBox(height: 12),
                DriverCommissionPanel(driverId: widget.driverId),
                const SizedBox(height: 15),
                DriverTripInbox(driverId: widget.driverId),
                const SizedBox(height: 12),
                const NoticeFeed(),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.48),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_on_outlined, color: green),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Markaad ONLINE tahay, goobtaada GPS-ka '
                          'waxaa lagu muujinayaa khariidadda rakaabka.',
                          textAlign: TextAlign.start,
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
          ),
        ],
      ),
    );
  }
}

// DRIVER DAILY EARNINGS SUMMARY
class DriverDailySummary extends StatelessWidget {
  final String driverId;
  const DriverDailySummary({super.key, required this.driverId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('trips')
          .where('driverId', isEqualTo: driverId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            color: card,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text('Dakhliga maanta lama akhrin karo: ${snapshot.error}'),
            ),
          );
        }

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = todayStart.add(const Duration(days: 1));
        final completedToday = (snapshot.data?.docs ?? []).where((doc) {
          final data = doc.data();
          final endedAt = data['endedAt'];
          if (data['status'] != 'completed' || endedAt is! Timestamp) {
            return false;
          }
          final completedAt = endedAt.toDate().toLocal();
          return !completedAt.isBefore(todayStart) &&
              completedAt.isBefore(todayEnd);
        }).toList();

        final totalFare = completedToday.fold<double>(
          0,
          (sum, doc) =>
              sum + ((doc.data()['fareSLSH'] as num?)?.toDouble() ?? 0),
        );

        return Card(
          color: card,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'DAKHLIGA MAANTA',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.account_balance_wallet,
                              color: green, size: 28),
                          const SizedBox(height: 6),
                          Text(
                            money(totalFare),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Lacagta maanta'),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 62, color: Colors.white24),
                    Expanded(
                      child: Column(
                        children: [
                          const Icon(Icons.local_taxi,
                              color: green, size: 28),
                          const SizedBox(height: 6),
                          Text(
                            '${completedToday.length}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Safarrada maanta'),
                        ],
                      ),
                    ),
                  ],
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// DRIVER TRIP REQUEST INBOX
class DriverTripInbox extends StatefulWidget {
  final String driverId;
  const DriverTripInbox({super.key, required this.driverId});

  @override
  State<DriverTripInbox> createState() => _DriverTripInboxState();
}

class _DriverTripInboxState extends State<DriverTripInbox> {
  StreamSubscription<Position>? tripPositionSubscription;
  String? trackingTripId;
  Position? lastPosition;
  bool updatingDistance = false;
  bool actionLoading = false;

  void showMessage(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Daar GPS-ka si safarka loo bilaabo.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Oggolaanshaha GPS-ka lama helin.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> respond(String tripId, String status) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      await db.collection('trips').doc(tripId).update({
        'status': status,
        'respondedAt': FieldValue.serverTimestamp(),
      });
      showMessage(status == 'accepted'
          ? 'Safarka waad aqbashay.'
          : 'Dalabka waad diiday.');
    } catch (e) {
      showMessage('Jawaabta lama kaydin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> startTrip(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final position = await currentPosition();
      await db.collection('trips').doc(tripId).update({
        'status': 'ongoing',
        'startedAt': FieldValue.serverTimestamp(),
        'startLatitude': position.latitude,
        'startLongitude': position.longitude,
        'lastLatitude': position.latitude,
        'lastLongitude': position.longitude,
        'distanceMeters': 0.0,
        'distanceUpdatedAt': FieldValue.serverTimestamp(),
      });
      lastPosition = position;
      beginTripTracking(tripId);
      showMessage('Safarka waa la bilaabay. GPS-ku wuxuu cabbirayaa masaafada.');
    } catch (e) {
      showMessage('Safarka lama bilaabi karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  void beginTripTracking(String tripId) {
    if (trackingTripId == tripId && tripPositionSubscription != null) return;
    tripPositionSubscription?.cancel();
    trackingTripId = tripId;
    tripPositionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((position) async {
      if (updatingDistance || trackingTripId != tripId) return;
      final previous = lastPosition;
      lastPosition = position;
      if (previous == null) return;
      if (position.accuracy > 50) return;
      final segment = Geolocator.distanceBetween(
        previous.latitude, previous.longitude,
        position.latitude, position.longitude,
      );
      if (segment < 2 || segment > 1000) return;
      updatingDistance = true;
      try {
        await db.runTransaction((transaction) async {
          final ref = db.collection('trips').doc(tripId);
          final snap = await transaction.get(ref);
          final data = snap.data();
          if (!snap.exists || data == null ||
              data['driverId'] != widget.driverId ||
              data['status'] != 'ongoing') return;
          final oldDistance =
              (data['distanceMeters'] as num?)?.toDouble() ?? 0;
          transaction.update(ref, {
            'distanceMeters': oldDistance + segment,
            'lastLatitude': position.latitude,
            'lastLongitude': position.longitude,
            'distanceUpdatedAt': FieldValue.serverTimestamp(),
          });
        });
      } catch (_) {
        // GPS tracking continues; next valid point can update the trip.
      } finally {
        updatingDistance = false;
      }
    }, onError: (error) {
      showMessage('GPS-ka safarka: $error');
    });
  }

  Future<void> endTrip(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final position = await currentPosition();
      final ref = db.collection('trips').doc(tripId);
      final snap = await ref.get();
      final data = snap.data();
      if (!snap.exists || data == null ||
          data['driverId'] != widget.driverId ||
          data['status'] != 'ongoing') {
        throw Exception('Safarkan hadda lama dhammeystiri karo.');
      }

      var distanceMeters = (data['distanceMeters'] as num?)?.toDouble() ?? 0;
      final lastLat = (data['lastLatitude'] as num?)?.toDouble();
      final lastLng = (data['lastLongitude'] as num?)?.toDouble();
      if (lastLat != null && lastLng != null && position.accuracy <= 50) {
        final finalSegment = Geolocator.distanceBetween(
          lastLat, lastLng, position.latitude, position.longitude,
        );
        if (finalSegment >= 2 && finalSegment <= 1000) {
          distanceMeters += finalSegment;
        }
      }

      final settings = await db.collection('settings').doc('app').get();
      final settingsData = settings.data() ?? {};
      final rate = (settingsData['farePerKm'] as num?)?.toDouble() ?? farePerKm;
      final pointsRate = (settingsData['pointsPerKm'] as num?)?.toDouble() ?? 1.76;
      final distanceKm = distanceMeters / 1000;
      final fare = distanceKm * rate;
      final points = distanceKm * pointsRate;

      await ref.update({
        'status': 'completed',
        'endedAt': FieldValue.serverTimestamp(),
        'distanceMeters': distanceMeters,
        'finalLatitude': position.latitude,
        'finalLongitude': position.longitude,
        'farePerKm': rate,
        'fareSLSH': double.parse(fare.toStringAsFixed(2)),
        'pointsEarned': double.parse(points.toStringAsFixed(2)),
      });

      tripPositionSubscription?.cancel();
      tripPositionSubscription = null;
      trackingTripId = null;
      lastPosition = null;
      showMessage('Safarku wuu dhammaaday. Lacagta: ${money(fare)}. Dhibco: ${points.toStringAsFixed(2)}');
    } catch (e) {
      showMessage('Safarka lama dhammeystiri karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  @override
  void dispose() {
    tripPositionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('trips')
          .where('driverId', isEqualTo: widget.driverId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Dalabyada lama akhrin karo: ${snapshot.error}');
        }
        final docs = snapshot.data?.docs ?? [];
        final ongoingTrips = docs.where((d) =>
          d.data()['status'] == 'ongoing').toList();
        final activeTrip = ongoingTrips.isEmpty ? null : ongoingTrips.first;
        final acceptedTrips = docs.where((d) =>
          d.data()['status'] == 'accepted').toList();
        if (activeTrip != null) {
          beginTripTracking(activeTrip.id);
        } else if (trackingTripId != null) {
          tripPositionSubscription?.cancel();
          tripPositionSubscription = null;
          trackingTripId = null;
          lastPosition = null;
        }

        final requests = docs.where((doc) =>
          doc.data()['status'] == 'requested').toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (activeTrip == null && acceptedTrips.isNotEmpty) ...[
              ...acceptedTrips.map((doc) => Card(
                color: card,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('SAFAR LA AQBALAY',
                          style: TextStyle(fontWeight: FontWeight.bold, color: green)),
                      Text('Rakaab: ${doc.data()['passengerPhone'] ?? '—'}'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: actionLoading ? null : () => startTrip(doc.id),
                        style: ElevatedButton.styleFrom(backgroundColor: green),
                        child: actionLoading
                            ? const CircularProgressIndicator()
                            : const Text('BILAAB SAFAR'),
                      ),
                    ],
                  ),
                ),
              )),
            ],
            if (activeTrip != null) ...[
              Card(
                color: card,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('SAFAR SOCDA',
                          style: TextStyle(fontWeight: FontWeight.bold, color: green)),
                      Text('Rakaab: ${activeTrip.data()['passengerPhone'] ?? '—'}'),
                      Text('Masaafada la cabbiray: ${(((activeTrip.data()['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2)} KM'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: actionLoading ? null : () => endTrip(activeTrip.id),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        child: actionLoading
                            ? const CircularProgressIndicator()
                            : const Text('DHAMMAAD SAFAR'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (requests.isEmpty && activeTrip == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Weli dalab safar kuuma iman.'),
                ),
              ),
            ...requests.map((doc) {
              final data = doc.data();
              return Card(
                color: card,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DALAB CUSUB',
                          style: TextStyle(fontWeight: FontWeight.bold, color: green)),
                      Text('Telefoonka rakaabka: ${data['passengerPhone'] ?? '—'}'),
                      Text('Meesha laga qaadayo: ${data['pickupLatitude']}, ${data['pickupLongitude']}'),
                      Text('Meesha loo socdo: ${data['destinationLatitude']}, ${data['destinationLongitude']}'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: actionLoading ? null : () => respond(doc.id, 'accepted'),
                              style: ElevatedButton.styleFrom(backgroundColor: green),
                              child: const Text('AQBAL'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: actionLoading ? null : () => respond(doc.id, 'rejected'),
                              child: const Text('DIID'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (activeTrip == null && requests.isEmpty)
              const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}


class DriverCommissionPanel extends StatelessWidget {
  final String driverId;
  const DriverCommissionPanel({super.key, required this.driverId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('drivers').doc(driverId).snapshots(),
      builder: (context, driverSnapshot) {
        final driver = driverSnapshot.data?.data() ?? {};
        final hold = driver['commissionHold'] == true;
        final count = (driver['commissionBatchCount'] as num?)?.toInt() ?? 0;
        final total = (driver['commissionPendingTotal'] as num?)?.toDouble() ?? 0;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('driverCommissions').where('driverId', isEqualTo: driverId).snapshots(),
          builder: (context, snapshot) {
            final rows = [...(snapshot.data?.docs ?? [])];
            rows.sort((a, b) {
              final at = a.data()['createdAt'];
              final bt = b.data()['createdAt'];
              final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
              final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
              return bm.compareTo(am);
            });
            return Card(
              color: card,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('KOMISHANKAYGA', style: TextStyle(color: green, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(money(total), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                    Text('$count / 50 safar oo xisaab-celin sugaya', style: const TextStyle(color: Colors.white70)),
                    if (hold) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: const Text('Sug inta lagaa jarayo komishanka si aad u sii wadato shaqada. Fadlan la xiriir maamulka RYAN TAXI.',
                          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w600)),
                      ),
                    ],
                    const Divider(height: 22),
                    const Text('SAFARRADA IYO KOMISHANKOODA', style: TextStyle(fontWeight: FontWeight.bold)),
                    if (rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Weli komishan safar laguma diiwaangelin.', style: TextStyle(color: Colors.white70)),
                      )
                    else
                      ...rows.map((doc) {
                        final row = doc.data();
                        final settled = row['status'] == 'settled';
                        final shortId = doc.id.substring(0, doc.id.length > 8 ? 8 : doc.id.length);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text('Safar #$shortId'),
                          subtitle: Text('Qiimaha: ${money((row['fareSLSH'] as num?) ?? 0)} • ${(row['commissionPercent'] as num?)?.toStringAsFixed(1) ?? '—'}%'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(money((row['commissionSLSH'] as num?) ?? 0), style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(settled ? 'La xisaab-celiyey' : 'Sugaya',
                                style: TextStyle(fontSize: 10, color: settled ? green : Colors.orange)),
                            ],
                          ),
                        );
                      }),
                    if (snapshot.connectionState == ConnectionState.waiting) const LinearProgressIndicator(),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}


class CommissionAdminPanel extends StatefulWidget {
  const CommissionAdminPanel({super.key});
  @override
  State<CommissionAdminPanel> createState() => _CommissionAdminPanelState();
}

class _CommissionAdminPanelState extends State<CommissionAdminPanel> {
  final rateController = TextEditingController();
  bool savingRate = false;
  final Set<String> settling = {};

  @override
  void dispose() {
    rateController.dispose();
    super.dispose();
  }

  Future<void> saveRate() async {
    final rate = double.tryParse(rateController.text.trim());
    if (rate == null || rate < 0 || rate > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geli boqolkiiba u dhexeeya 0 iyo 100.')),
      );
      return;
    }
    setState(() => savingRate = true);
    try {
      await db.collection('settings').doc('app').set({
        'commissionPercent': rate,
        'commissionUpdatedAt': FieldValue.serverTimestamp(),
        'commissionUpdatedBy': adminUid,
      }, SetOptions(merge: true));
      rateController.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Boqolkiiba komishanka waa la kaydiyey.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydintu way fashilantay: $e')),
      );
    } finally {
      if (mounted) setState(() => savingRate = false);
    }
  }

  Future<void> settleDriver(String driverId) async {
    if (settling.contains(driverId)) return;
    setState(() => settling.add(driverId));
    try {
      final pending = await db.collection('driverCommissions')
          .where('driverId', isEqualTo: driverId)
          .where('status', isEqualTo: 'pending')
          .get();
      final batch = db.batch();
      for (final row in pending.docs) {
        batch.update(row.reference, {
          'status': 'settled',
          'settledAt': FieldValue.serverTimestamp(),
          'settledBy': adminUid,
        });
      }
      batch.update(db.collection('drivers').doc(driverId), {
        'commissionBatchCount': 0,
        'commissionPendingTotal': 0,
        'commissionHold': false,
        'commissionHoldAt': FieldValue.delete(),
        'commissionLastSettledAt': FieldValue.serverTimestamp(),
        'commissionLastSettledBy': adminUid,
      });
      await batch.commit();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Xisaab-celinta waa la dhammeystiray; taariikhda safarradana waa la ilaaliyey.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Xisaab-celintu way fashilantay: $e')),
      );
    } finally {
      if (mounted) setState(() => settling.remove(driverId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: db.collection('settings').doc('app').snapshots(),
          builder: (context, snapshot) {
            final rate = (snapshot.data?.data()?['commissionPercent'] as num?)?.toDouble() ?? 10;
            return Card(
              color: card,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('BOQOLKIIBA KOMISHANKA', style: TextStyle(color: green, fontWeight: FontWeight.bold)),
                    Text('Heerka hadda: ${rate.toStringAsFixed(1)}%'),
                    TextField(
                      controller: rateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Boqolkiiba cusub (0–100)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: savingRate ? null : saveRate,
                      child: savingRate ? const CircularProgressIndicator() : const Text('KAYDI KOMISHANKA'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('drivers').snapshots(),
          builder: (context, snapshot) {
            final drivers = snapshot.data?.docs ?? [];
            if (drivers.isEmpty) return const Text('Weli darawal lama diiwaangelin.');
            return Column(
              children: drivers.map((driverDoc) {
                final data = driverDoc.data();
                final count = (data['commissionBatchCount'] as num?)?.toInt() ?? 0;
                final total = (data['commissionPendingTotal'] as num?)?.toDouble() ?? 0;
                final hold = data['commissionHold'] == true;
                return Card(
                  color: card,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(data['name']?.toString() ?? 'Darawal', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('Telefoon: ${data['phone'] ?? '—'}'),
                        Text('Safarrada xisaab-celinta: $count / 50'),
                        Text('Komishanka ururay: ${money(total)}'),
                        if (hold) const Text('50 SAFAR — XISAAB-CELIN SUGAYSA',
                          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: db.collection('driverCommissions').where('driverId', isEqualTo: driverDoc.id).snapshots(),
                          builder: (context, ledgerSnapshot) {
                            final rows = ledgerSnapshot.data?.docs ?? [];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Divider(),
                                const Text('TAARIIKHDA KOMISHANKA', style: TextStyle(fontWeight: FontWeight.bold)),
                                ...rows.map((row) {
                                  final item = row.data();
                                  return ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text('Safar #${row.id.substring(0, row.id.length > 8 ? 8 : row.id.length)}'),
                                    subtitle: Text('Qiime: ${money((item['fareSLSH'] as num?) ?? 0)}'),
                                    trailing: Text(money((item['commissionSLSH'] as num?) ?? 0)),
                                  );
                                }),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: (count == 0 && !hold) || settling.contains(driverDoc.id)
                              ? null : () => settleDriver(driverDoc.id),
                          child: settling.contains(driverDoc.id)
                              ? const CircularProgressIndicator()
                              : const Text('XISAAB-CELINTA DHAMMEE'),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ADMIN LOGIN
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final username = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool hidePassword = true;

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> login() async {
    if (username.text.trim() != adminUsername) {
      message('Username-ka waa khaldan yahay.');
      return;
    }

    if (password.text.isEmpty) {
      message('Geli password-ka.');
      return;
    }

    setState(() => loading = true);

    try {
      final result = await auth.signInWithEmailAndPassword(
        email: adminEmail,
        password: password.text,
      );

      if (result.user?.uid != adminUid) {
        await auth.signOut();
        message('Koontadani ma aha Admin-ka la oggolaaday.');
        return;
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
      );
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Username ama password khaldan.');
    } catch (e) {
      message('Gelitaanka wuu fashilmay: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RYAN TAXI ADMIN')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              const Icon(
                Icons.admin_panel_settings,
                color: green,
                size: 90,
              ),
              const SizedBox(height: 25),
              const Text(
                'ADMIN LOGIN',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: username,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: password,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => hidePassword = !hidePassword),
                    icon: Icon(
                      hidePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  style: ElevatedButton.styleFrom(backgroundColor: green),
                  child: loading
                      ? const CircularProgressIndicator()
                      : const Text('LOGIN'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ADMIN ADDS A DRIVER WITHOUT CLOUD FUNCTIONS
class AddDriverForm extends StatefulWidget {
  const AddDriverForm({super.key});

  @override
  State<AddDriverForm> createState() => _AddDriverFormState();
}

class _AddDriverFormState extends State<AddDriverForm> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final vehicle = TextEditingController();
  final plate = TextEditingController();
  bool loading = false;

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> addDriver() async {
    final driverName = name.text.trim();
    final normalizedPhone = normalizeDriverPhone(phone.text);
    final digits = normalizedPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final car = vehicle.text.trim();
    final carPlate = plate.text.trim();

    if (driverName.isEmpty || car.isEmpty || carPlate.isEmpty ||
        digits.length < 11 || digits.length > 13) {
      message('Fadlan buuxi magaca, telefoon sax ah, gaariga iyo taarikada.');
      return;
    }
    if (auth.currentUser?.uid != adminUid) {
      message('Kaliya maamulka ayaa darawal ku dari kara.');
      return;
    }

    setState(() => loading = true);
    FirebaseApp? creatorApp;
    FirebaseAuth? creatorAuth;
    User? createdUser;
    bool profileSaved = false;

    try {
      final existing = await db.collection('drivers')
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 20));

      if (existing.docs.isNotEmpty) {
        throw Exception('Telefoonkan darawal kale ayaa hore loogu diiwaangeliyey.');
      }

      final loginEmail = driverAuthEmail(normalizedPhone);
      final generatedPassword = generateDriverPassword();

      creatorApp = await Firebase.initializeApp(
        name: 'driverCreator_${DateTime.now().microsecondsSinceEpoch}',
        options: Firebase.app().options,
      ).timeout(const Duration(seconds: 20));

      creatorAuth = FirebaseAuth.instanceFor(app: creatorApp);
      final credential = await creatorAuth.createUserWithEmailAndPassword(
        email: loginEmail,
        password: generatedPassword,
      ).timeout(const Duration(seconds: 25));

      createdUser = credential.user;
      if (createdUser == null) {
        throw Exception('Akoonka darawalka lama abuuri karin.');
      }

      await db.collection('drivers').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'name': driverName,
        'phone': normalizedPhone,
        'authEmail': loginEmail,
        'vehicle': car,
        'plate': carPlate,
        'status': 'approved',
        'online': false,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': adminUid,
      }).timeout(const Duration(seconds: 20));
      profileSaved = true;

      // RTDB status is a secondary step. Its failure must not erase a valid
      // Authentication account and Firestore profile or hide the password.
      String? statusWarning;
      try {
        await rtdb.ref('driverStatus/${createdUser.uid}')
            .set('approved')
            .timeout(const Duration(seconds: 12));
      } catch (e) {
        statusWarning = e.toString();
      }

      name.clear();
      phone.clear();
      vehicle.clear();
      plate.clear();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('DARAWALKA WAA LA KU DARAY'),
          content: SingleChildScrollView(
            child: SelectableText(
              'Magaca: $driverName\\n'
              'Telefoon: $normalizedPhone\\n'
              'Login email: $loginEmail\\n\\n'
              'PASSWORD-KA DARAWALKA:\\n$generatedPassword\\n\\n'
              'U dhiib darawalka. Password-kan mar dambe dib looma soo bandhigi karo.'
              '${statusWarning == null ? '' : '\\n\\nFIIRO: Xaaladda darawalka laguma qorin Realtime Database. Maamulka ha hubiyo internet-ka iyo RTDB Rules-ka. Faahfaahin: $statusWarning'}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('HAGAAG'),
            ),
          ],
        ),
      );
    } catch (e) {
      // Roll back only if the Firestore profile was never saved. Once saved,
      // keep the account so a later RTDB/network problem cannot orphan it.
      if (createdUser != null && !profileSaved) {
        try {
          await db.collection('drivers').doc(createdUser.uid).delete()
              .timeout(const Duration(seconds: 10));
        } catch (_) {}
        try {
          await rtdb.ref('driverStatus/${createdUser.uid}').remove()
              .timeout(const Duration(seconds: 10));
        } catch (_) {}
        try {
          await creatorAuth?.currentUser?.delete()
              .timeout(const Duration(seconds: 10));
        } catch (_) {}
      }
      message('Darawal ku daristiisu way fashilantay: $e');
    } finally {
      if (mounted) setState(() => loading = false);
      try {
        await creatorAuth?.signOut().timeout(const Duration(seconds: 5));
      } catch (_) {}
      try {
        await creatorApp?.delete().timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
  }

  Widget field(String label, TextEditingController controller, IconData icon,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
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
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            field('NAME', name, Icons.person),
            field('PHONE', phone, Icons.phone, type: TextInputType.phone),
            field('CAR NAME', vehicle, Icons.directions_car),
            field('PLATE NUMBER', plate, Icons.confirmation_number),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : addDriver,
                style: ElevatedButton.styleFrom(backgroundColor: green),
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('ADD DRIVER'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ADMIN LIVE MAP - realtime locations of approved online drivers
class AdminLiveMap extends StatelessWidget {
  const AdminLiveMap({super.key});

  void showDriverDetails(
    BuildContext context,
    String driverId,
    Map<String, dynamic> driver,
    Map<String, dynamic> location,
  ) {
    final lat = (location['latitude'] as num?)?.toDouble();
    final lng = (location['longitude'] as num?)?.toDouble();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(driver['name']?.toString() ?? 'Darawal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Telefoon: ${driver['phone'] ?? '—'}'),
            Text('Gaari: ${driver['vehicle'] ?? '—'}'),
            Text('Taariko: ${driver['plate'] ?? '—'}'),
            if (lat != null && lng != null)
              Text('Goobta: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'),
            Text('UID: $driverId'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('XIR'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (auth.currentUser?.uid != adminUid) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Khariidaddan waxaa geli kara maamulka oo keliya.'),
        ),
      );
    }

    return StreamBuilder<DatabaseEvent>(
      stream: rtdb.ref('onlineDrivers').onValue,
      builder: (context, locationSnapshot) {
        if (locationSnapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Goobaha darawallada lama soo akhrin karo.'),
            ),
          );
        }

        final locations = <String, Map<String, dynamic>>{};
        final raw = locationSnapshot.data?.snapshot.value;
        if (raw is Map) {
          for (final entry in raw.entries) {
            if (entry.value is Map) {
              final value = Map<String, dynamic>.from(entry.value as Map);
              if (value['latitude'] is num && value['longitude'] is num) {
                locations[entry.key.toString()] = value;
              }
            }
          }
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('drivers').snapshots(),
          builder: (context, driversSnapshot) {
            final drivers = <String, Map<String, dynamic>>{};
            for (final doc in driversSnapshot.data?.docs ?? []) {
              drivers[doc.id] = doc.data();
            }

            final visibleIds = locations.keys.where((id) {
              final driver = drivers[id];
              return driver != null &&
                  driver['status'] == 'approved' &&
                  driver['online'] == true;
            }).toList();

            final markers = <Marker>[];
            for (final id in visibleIds) {
              final location = locations[id]!;
              final driver = drivers[id]!;
              markers.add(
                Marker(
                  point: LatLng(
                    (location['latitude'] as num).toDouble(),
                    (location['longitude'] as num).toDouble(),
                  ),
                  width: 58,
                  height: 62,
                  child: GestureDetector(
                    onTap: () => showDriverDetails(
                      context, id, driver, location,
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_taxi, color: Colors.amber, size: 38),
                        Icon(Icons.circle, color: green, size: 9),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Card(
              color: card,
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    child: Row(
                      children: [
                        const Icon(Icons.radar, color: green),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'DARAWALLADA LIVE',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          '${visibleIds.length} ONLINE',
                          style: const TextStyle(
                            color: green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 330,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: hargeisaCenter,
                        initialZoom: 12,
                        minZoom: 5,
                        maxZoom: 19,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.ryantaxi.ryan_taxi',
                        ),
                        MarkerLayer(markers: markers),
                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution('OpenStreetMap contributors'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (driversSnapshot.hasError || locationSnapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: Text('Xogta darawallada waxaa ku yimid khalad.'),
                    )
                  else if (visibleIds.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Hadda ma jiro darawal ONLINE ah oo goobtiisu muuqato.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ...visibleIds.map((id) {
                      final driver = drivers[id]!;
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.local_taxi, color: green),
                        title: Text(driver['name']?.toString() ?? 'Darawal'),
                        subtitle: Text(
                          '${driver['vehicle'] ?? 'Gaari'} • ${driver['plate'] ?? 'Taariko lama hayo'}',
                        ),
                        trailing: const Icon(Icons.circle, color: green, size: 10),
                        onTap: () => showDriverDetails(
                          context, id, driver, locations[id]!,
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ADMIN DASHBOARD
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Future<void> logout(BuildContext context) async {
    await auth.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      (_) => false,
    );
  }

  Widget _adminHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF183B36), Color(0xFF101C2B)],
        ),
        border: Border.all(color: green.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: green.withOpacity(0.16),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(Icons.admin_panel_settings,
                color: green, size: 30),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CONTROL CENTER',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    )),
                SizedBox(height: 5),
                Text('KU SOO DHAWOOW MAAMULE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    )),
                SizedBox(height: 3),
                Text('Maamul guud ee RYAN TAXI',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.verified_user, color: green, size: 22),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101C2B),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.local_taxi, color: green),
            SizedBox(width: 9),
            Text('RYAN TAXI',
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
            SizedBox(width: 7),
            Text('ADMIN',
                style: TextStyle(
                  color: green,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                )),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ka bax maamulka',
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('drivers').snapshots(),
        builder: (context, driversSnapshot) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('trips').snapshots(),
            builder: (context, tripsSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: db.collection('passengers').snapshots(),
                builder: (context, passengersSnapshot) {
                  final drivers = driversSnapshot.data?.docs ?? [];
                  final trips = tripsSnapshot.data?.docs ?? [];
                  final passengers = passengersSnapshot.data?.docs ?? [];
                  final pending = drivers.where(
                    (d) => d.data()['status'] == 'pending',
                  ).length;
                  final online = drivers.where(
                    (d) => d.data()['online'] == true &&
                        d.data()['status'] == 'approved',
                  ).length;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                    children: [
                      _adminHeader(),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(
                            child: Text('DULMAR GUUD',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                )),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: green.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('LIVE DATA',
                                style: TextStyle(
                                  color: green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                )),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.55,
                        children: [
                          StatCard(
                            title: 'Darawallada',
                            value: '${drivers.length}',
                            icon: Icons.directions_car_rounded,
                          ),
                          StatCard(
                            title: 'Sugaya ansixinta',
                            value: '$pending',
                            icon: Icons.pending_actions_rounded,
                          ),
                          StatCard(
                            title: 'Rakaabka',
                            value: '${passengers.length}',
                            icon: Icons.people_alt_rounded,
                          ),
                          StatCard(
                            title: 'Safarrada',
                            value: '${trips.length}',
                            icon: Icons.route_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF142235),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.wifi_tethering,
                                color: green, size: 20),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Text('Darawallo hadda ONLINE ah',
                                  style: TextStyle(color: Colors.white70)),
                            ),
                            Text('$online',
                                style: const TextStyle(
                                  color: green,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const SectionTitle('KHARIIDADDA DARAWALLADA'),
                      const AdminLiveMap(),
                      const SizedBox(height: 22),
                      const SectionTitle('KOMISHANKA DARAWALLADA'),
                      const CommissionAdminPanel(),
                      const SizedBox(height: 22),
                      const SectionTitle('KU DAR DARAWAL'),
                      const AddDriverForm(),
                      const SizedBox(height: 22),
                      const SectionTitle('MAAMUL DARAWALLADA'),
                      if (drivers.isEmpty)
                        const EmptyText('Weli darawal isma diiwaangelin.')
                      else
                        ...drivers.map((doc) => DriverAdminCard(
                              id: doc.id,
                              data: doc.data(),
                            )),
                      const SizedBox(height: 22),
                      const SectionTitle('MAAMUL RAKAABKA'),
                      if (passengers.isEmpty)
                        const EmptyText('Weli rakaab isma diiwaangelin.')
                      else
                        ...passengers.map((doc) {
                          final data = doc.data();
                          final phone = data['phone']?.toString() ?? '—';
                          return Card(
                            color: const Color(0xFF142235),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: const BorderSide(color: Colors.white10),
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF203B4B),
                                child: Icon(Icons.person, color: green),
                              ),
                              title: Text(phone,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text('UID: ${doc.id}',
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 11)),
                            ),
                          );
                        }),
                      const SizedBox(height: 22),
                      const SectionTitle('QIIMAHA SAFARKA'),
                      const FareSettings(),
                      const SizedBox(height: 22),
                      const SectionTitle('SAFARRADA'),
                      if (trips.isEmpty)
                        const EmptyText('Weli safar lama diiwaangelin.')
                      else
                        ...trips.map((doc) {
                          final data = doc.data();
                          return Card(
                            color: const Color(0xFF142235),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: const BorderSide(color: Colors.white10),
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF203B4B),
                                child: Icon(Icons.route, color: green),
                              ),
                              title: Text(
                                data['driverName']?.toString() ?? 'Darawal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Rakaab: ${data['passengerPhone'] ?? '—'}'
                                '\nXaalad: ${data['status'] ?? 'unknown'}'
                                '\nMasaafad: ${(((data['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2)} KM'
                                '\nDhibco: ${data['pointsEarned'] ?? 0}',
                                style: const TextStyle(
                                    color: Colors.white60, height: 1.5),
                              ),
                              trailing: Text(
                                data['fareSLSH'] == null
                                    ? '—'
                                    : money(data['fareSLSH'] as num),
                                style: const TextStyle(
                                  color: green,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 22),
                      const SectionTitle('OGEYSIIS'),
                      const NoticeCreator(),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: green, size: 27),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: green,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class EmptyText extends StatelessWidget {
  final String text;
  const EmptyText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(text, style: const TextStyle(color: Colors.white70)),
    );
  }
}

// DRIVER APPROVAL
class DriverAdminCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const DriverAdminCard({
    super.key,
    required this.id,
    required this.data,
  });

  Future<void> changeStatus(
    BuildContext context,
    String status,
  ) async {
    try {
      await db.collection('drivers').doc(id).update({
        'status': status,
        'online': false,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      // Darawalka wuxuu ka akhrisanayaa xaaladdiisa RTDB.
      await rtdb.ref('driverStatus/$id').set(status);

      // Haddii la joojiyo, khariidadda waa laga saarayaa.
      if (status != 'approved') {
        await rtdb.ref('onlineDrivers/$id').remove();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Darawalka waxaa loo beddelay: $status')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Khalad: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = data['status']?.toString() ?? 'pending';

    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['name']?.toString() ?? 'Magac la’aan',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            Text('Telefoon: ${data['phone'] ?? '—'}'),
            Text('Gaadhi: ${data['vehicle'] ?? '—'}'),
            Text('Taariko: ${data['plate'] ?? '—'}'),
            const SizedBox(height: 6),
            Text('Xaalad: $status'),


            if (status == 'pending')
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () => changeStatus(context, 'approved'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                    ),
                    child: const Text('ANSIXI'),
                  ),
                  OutlinedButton(
                    onPressed: () => changeStatus(context, 'rejected'),
                    child: const Text('DIID'),
                  ),
                ],
              ),
            if (status == 'approved')
              OutlinedButton(
                onPressed: () => changeStatus(context, 'suspended'),
                child: const Text('JOOJI DARAWALKA'),
              ),
            if (status == 'suspended')
              ElevatedButton(
                onPressed: () => changeStatus(context, 'approved'),
                child: const Text('DIB U FUR'),
              ),
          ],
        ),
      ),
    );
  }
}

// FARE SETTINGS
class FareSettings extends StatefulWidget {
  const FareSettings({super.key});

  @override
  State<FareSettings> createState() => _FareSettingsState();
}

class _FareSettingsState extends State<FareSettings> {
  final controller = TextEditingController();
  final pointsController = TextEditingController();
  bool loading = false;

  Future<void> saveFare() async {
    final value = num.tryParse(controller.text.trim());
    final pointsRate = num.tryParse(pointsController.text.trim());

    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geli qiime sax ah halkii KM.')),
      );
      return;
    }
    if (pointsRate == null || pointsRate < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geli dhibco sax ah halkii KM.')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      await db.collection('settings').doc('app').set({
        'farePerKm': value,
        'pointsPerKm': pointsRate,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': auth.currentUser?.uid,
      }, SetOptions(merge: true));

      controller.clear();
      pointsController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Qiimaha iyo dhibcaha waa la kaydiyey.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kaydintu way fashilantay: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    pointsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: db.collection('settings').doc('app').snapshots(),
              builder: (context, snapshot) {
                final settings = snapshot.data?.data() ?? {};
                final value = settings['farePerKm'];
                final points = settings['pointsPerKm'];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Qiimaha hadda: ${money(value is num ? value : farePerKm)} / KM',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Dhibcaha hadda: ${(points is num ? points : 1.76).toStringAsFixed(2)} / KM'),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Qiime halkii KM (SLSH)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pointsController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Dhibco halkii KM',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : saveFare,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('KAYDI QIIMAHA IYO Dhibcaha'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoticeFeed extends StatelessWidget {
  const NoticeFeed({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('notices')
          .orderBy('createdAt', descending: true)
          .limit(2)
          .snapshots(),
      builder: (context, snapshot) {
        final notices = snapshot.data?.docs ?? [];
        if (notices.isEmpty) return const SizedBox.shrink();
        return Column(
          children: notices.map((doc) => Card(
            color: card,
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.campaign, color: green),
              title: Text(doc.data()['message']?.toString() ?? ''),
            ),
          )).toList(),
        );
      },
    );
  }
}

// ADMIN NOTICES
class NoticeCreator extends StatefulWidget {
  const NoticeCreator({super.key});

  @override
  State<NoticeCreator> createState() => _NoticeCreatorState();
}

class _NoticeCreatorState extends State<NoticeCreator> {
  final controller = TextEditingController();
  bool loading = false;

  Future<void> sendNotice() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    setState(() => loading = true);

    try {
      await db.collection('notices').add({
        'message': text,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': auth.currentUser?.uid,
      });
      controller.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ogeysiiska waa la kaydiyey.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Khalad: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Qor ogeysiiska',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : sendNotice,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text('DIR OGEYSIIS'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
