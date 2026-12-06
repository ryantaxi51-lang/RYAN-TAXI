// RYAN TAXI: city-specific distance and waiting fares; no base fare.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

const String tripNotificationChannelId = 'ryan_trip_requests_v4';
final FlutterLocalNotificationsPlugin tripNotifications =
    FlutterLocalNotificationsPlugin();

Future<void> initializeTripNotifications() async {
  const initialization = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await tripNotifications.initialize(initialization);

  final androidNotifications = tripNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await androidNotifications?.createNotificationChannel(
    const AndroidNotificationChannel(
      tripNotificationChannelId,
      'Dalabyada cusub ee RYAN TAXI',
      description: 'Dhawaaq iyo gariir marka rakaab cusub dalab soo diro.',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    ),
  );

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title ??
        message.data['title']?.toString() ??
        'DALAB CUSUB • RYAN TAXI';
    final body = notification?.body ??
        message.data['body']?.toString() ??
        'Rakaab cusub ayaa kuu soo diray dalab.';
    unawaited(tripNotifications.show(
      message.messageId?.hashCode ?? message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          tripNotificationChannelId,
          'Dalabyada cusub ee RYAN TAXI',
          channelDescription: 'Dhawaaq iyo gariir marka rakaab cusub dalab soo diro.',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
              enableVibration: true,
          category: AndroidNotificationCategory.call,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          ticker: 'DALAB CUSUB • RYAN TAXI',
        ),
      ),
    ));
  });
}

class AppLanguage {
  static const supported = <String>['en', 'so', 'ar'];
  static String? current;
  static final ValueNotifier<String> locale = ValueNotifier<String>('so');
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('ryan_app_language');
    current = supported.contains(saved) ? saved : null;
    locale.value = current ?? 'so';
  }
  static Future<void> set(String language) async {
    if (!supported.contains(language)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ryan_app_language', language);
    current = language;
    locale.value = language;
  }
  static String text({required String en, required String so, required String ar}) {
    switch (locale.value) { case 'en': return en; case 'ar': return ar; default: return so; }
  }
}
class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});
  Future<void> _choose(BuildContext context, String code) async {
    await AppLanguage.set(code);
    if (context.mounted) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF191919),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.language_rounded, color: Color(0xFF43A653), size: 66),
          const SizedBox(height: 22),
          const Text('Choose your language', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Dooro luuqaddaada • اختر لغتك', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 30),
          _LanguageOption(title: 'English', subtitle: 'Continue in English', code: 'en', onTap: () => _choose(context, 'en')),
          const SizedBox(height: 12),
          _LanguageOption(title: 'Soomaali', subtitle: 'Ku sii wad Af-Soomaali', code: 'so', onTap: () => _choose(context, 'so')),
          const SizedBox(height: 12),
          _LanguageOption(title: 'العربية', subtitle: 'المتابعة باللغة العربية', code: 'ar', onTap: () => _choose(context, 'ar'), rtl: true),
        ]),
      ),
    ))),
  );
}
class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.title, required this.subtitle, required this.code, required this.onTap, this.rtl = false});
  final String title, subtitle, code;
  final VoidCallback onTap;
  final bool rtl;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF263238), borderRadius: BorderRadius.circular(14),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(14),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: Row(textDirection: rtl ? TextDirection.rtl : TextDirection.ltr, children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF43A653), size: 25),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ])),
          const Icon(Icons.chevron_right, color: Colors.white54),
        ]),
      ),
    ),
  );
}
class LanguagePickerButton extends StatelessWidget {
  const LanguagePickerButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LanguageSelectionScreen())),
    icon: const Icon(Icons.language, size: 18), label: const Text('Language / Luuqad / اللغة'),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeTripNotifications();
  FlutterForegroundTask.initCommunicationPort();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'ryan_taxi_driver_online',
      channelName: 'RYAN TAXI - Darawal ONLINE',
      channelDescription:
          'La socodka goobta darawalka inta uu ONLINE yahay.',
      onlyAlertOnce: true,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: false,
      playSound: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(5000),
      autoRunOnBoot: false,
      autoRunOnMyPackageReplaced: false,
      allowWakeLock: true,
      allowWifiLock: true,
    ),
  );
  await AppLanguage.load();
  runApp(const RyanTaxiApp());
}

const green = Color(0xFF43A653);
const dark = Color(0xFF191919);
const card = Color(0xFF263238);

const adminUid = 'hXMwa0PlTSZ5Bea29qacQHRBdMc2';
const adminEmail = 'ryanadmin@ryantaxi.app';
const adminUsername = 'ryanadmin';

const double farePerKm = 7000;

// Build-time app separation. The legacy combined build remains the default until both flavors are verified.
const String ryanAppMode = String.fromEnvironment('RYAN_APP_MODE', defaultValue: 'combined');
bool get isRyanDriveBuild => ryanAppMode == 'driver';
Widget initialEntryScreen() => isRyanDriveBuild ? const RyanDriveEntryScreen() : const PhoneLoginScreen();

// Injected by GitHub Actions at APK build time; public Mapbox token is client-side.
const String mapboxAccessToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

// Xarunta Hargeysa
const LatLng hargeisaCenter = LatLng(9.5624, 44.0770);

const defaultServiceAreas = <Map<String, dynamic>>[
  {'id': 'hargeisa', 'name': 'Hargeysa', 'centerLat': 9.5624, 'centerLng': 44.0770, 'radiusKm': 35.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
  {'id': 'burco', 'name': 'Burco', 'centerLat': 9.5220, 'centerLng': 45.5330, 'radiusKm': 25.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
  {'id': 'berbera', 'name': 'Berbera', 'centerLat': 10.4396, 'centerLng': 45.0140, 'radiusKm': 25.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
  {'id': 'boorama', 'name': 'Boorama', 'centerLat': 9.9330, 'centerLng': 43.1830, 'radiusKm': 20.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
  {'id': 'ceerigaabo', 'name': 'Ceerigaabo', 'centerLat': 10.6160, 'centerLng': 47.3670, 'radiusKm': 20.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
  {'id': 'gebiley', 'name': 'Gebiley', 'centerLat': 9.7160, 'centerLng': 43.6170, 'radiusKm': 20.0, 'farePerKm': 7000, 'waitingPerMinute': 500},
];

Future<Map<String, dynamic>?> findServiceArea(double latitude, double longitude) async {
  final snapshot = await db.collection('serviceAreas')
      .where('enabled', isEqualTo: true).get();
  Map<String, dynamic>? selected;
  double nearest = double.infinity;
  for (final doc in snapshot.docs) {
    final data = doc.data();
    final lat = data['centerLat'];
    final lng = data['centerLng'];
    final radius = data['radiusKm'];
    if (lat is! num || lng is! num || radius is! num) continue;
    final distance = Geolocator.distanceBetween(
      latitude, longitude, lat.toDouble(), lng.toDouble(),
    ) / 1000;
    if (distance <= radius.toDouble() && distance < nearest) {
      nearest = distance;
      selected = {'id': doc.id, 'name': data['name']?.toString() ?? doc.id};
    }
  }
  return selected;
}


final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;
final rtdb = FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL: 'https://ryan-taxi-default-rtdb.europe-west1.firebasedatabase.app',
);

const String r2DriverDocsEndpoint = 'https://ryan-taxi-driver-docs.cabdihakiimjaamac112.workers.dev';

Future<String> uploadR2DriverDocument(
  XFile image,
  String type, {
  FirebaseAuth? firebaseAuth,
  String? ownerUid,
}) async {
  const allowed = {'profile', 'vehicle_book', 'licence', 'identity_card'};
  if (!allowed.contains(type)) throw Exception('Nooca dukumentiga lama oggola.');
  final ext = image.name.split('.').last.toLowerCase();
  if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(ext)) {
    throw Exception('Sawirku waa inuu noqdaa JPG, PNG ama WEBP.');
  }
  final file = File(image.path);
  if (await file.length() > 5 * 1024 * 1024) {
    throw Exception('Sawir kasta waa inuu ka yaraadaa 5 MB.');
  }
  final user = (firebaseAuth ?? auth).currentUser;
  if (user == null) throw Exception('Akoonka Firebase ma jiro.');
  final token = await user.getIdToken(true);
  if (token == null || token.isEmpty) throw Exception('Firebase token lama helin.');
  final request = http.MultipartRequest('POST', Uri.parse(r2DriverDocsEndpoint + '/upload'));
  request.headers['Authorization'] = 'Bearer ' + token;
  request.fields['type'] = type;
  if (ownerUid != null) request.fields['ownerUid'] = ownerUid;
  request.files.add(await http.MultipartFile.fromPath('file', image.path));
  final streamed = await request.send().timeout(const Duration(seconds: 90));
  final response = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 20));
  if (response.statusCode != 201) {
    throw Exception('R2 upload wuu fashilmay (' + response.statusCode.toString() + '): ' + response.body);
  }
  final data = jsonDecode(response.body);
  final url = data is Map ? data['url']?.toString() : null;
  if (url == null || url.isEmpty) throw Exception('R2 URL lama helin.');
  return url;
}

class AuthenticatedDriverImage extends StatefulWidget {
  const AuthenticatedDriverImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  State<AuthenticatedDriverImage> createState() => _AuthenticatedDriverImageState();
}

class _AuthenticatedDriverImageState extends State<AuthenticatedDriverImage> {
  Future<String?>? _token;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedDriverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _loadToken();
  }

  void _loadToken() {
    _token = FirebaseAuth.instance.currentUser?.getIdToken();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.url.startsWith(r2DriverDocsEndpoint)) {
      return Image.network(widget.url, width: widget.width, height: widget.height,
        fit: widget.fit, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    }
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(width: widget.width, height: widget.height,
            child: const Center(child: CircularProgressIndicator()));
        }
        final token = snapshot.data;
        if (token == null || token.isEmpty) {
          return SizedBox(width: widget.width, height: widget.height,
            child: const Center(child: Icon(Icons.lock_outline)));
        }
        return Image.network(widget.url,
          headers: {'Authorization': 'Bearer ' + token},
          width: widget.width, height: widget.height, fit: widget.fit,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
      },
    );
  }
}

// Android foreground location task. It remains active when the driver locks
// the phone, while the persistent notification makes tracking visible.
@pragma('vm:entry-point')
void startRyanTaxiDriverLocationTask() {
  FlutterForegroundTask.setTaskHandler(RyanTaxiDriverLocationTaskHandler());
}

class RyanTaxiDriverLocationTaskHandler extends TaskHandler {
  String? _driverId;
  String? _vehicleType;
  String? _cityId;
  bool _ready = false;
  bool _initializing = false;
  bool _updating = false;
  String? _lastNotificationText;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await _initialize();
  }

  Future<void> _initialize() async {
    if (_initializing || _ready) return;
    _initializing = true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      final uid = await FlutterForegroundTask.getData(key: 'ryan_driver_uid');
      final vehicle = await FlutterForegroundTask.getData(key: 'ryan_driver_vehicle');
      final city = await FlutterForegroundTask.getData(key: 'ryan_driver_city');
      if (uid is! String || uid.isEmpty ||
          vehicle is! String || !['taxi', 'bajaj'].contains(vehicle) ||
          city is! String || city.isEmpty) {
        throw Exception('Xogta darawalka ee background service lama helin.');
      }

      final user = await FirebaseAuth.instance.authStateChanges().first
          .timeout(const Duration(seconds: 12));
      if (user == null || user.uid != uid) {
        throw Exception('Firebase Auth ma xaqiijin akoonka darawalka.');
      }

      _driverId = uid;
      _vehicleType = vehicle;
      _cityId = city;
      _ready = true;

      await rtdb.ref('onlineDrivers/$uid').onDisconnect().remove()
          .timeout(const Duration(seconds: 8));
      await _publishLocation();
    } catch (e) {
      debugPrint('RYAN TAXI background location init failed: $e');
      _setNotification('Xiriirka GPS-ka dib ayaa loo hubinayaa.');
    } finally {
      _initializing = false;
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    // The foreground task is shutting down; stop scheduling location updates.
    _ready = false;
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (!_ready) {
      unawaited(_initialize());
      return;
    }
    unawaited(_publishLocation());
  }

  Future<void> _publishLocation() async {
    if (!_ready || _updating ||
        _driverId == null || _vehicleType == null || _cityId == null) {
      return;
    }
    _updating = true;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      ).timeout(const Duration(seconds: 12));

      await rtdb.ref('onlineDrivers/$_driverId').update({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'vehicleType': _vehicleType,
        'cityId': _cityId,
        'updatedAt': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 10));

      _setNotification('ONLINE • GPS-ku wuu shaqaynayaa.');
    } catch (e) {
      debugPrint('RYAN TAXI background location update failed: $e');
      _setNotification('ONLINE • GPS dib ayaa loo xiriirinayaa.');
    } finally {
      _updating = false;
    }
  }

  void _setNotification(String text) {
    if (_lastNotificationText == text) return;
    _lastNotificationText = text;
    unawaited(FlutterForegroundTask.updateService(
      notificationTitle: 'RYAN TAXI - DARAWAL ONLINE',
      notificationText: text,
    ));
  }
}

String money(num amount) => 'SLSH ${amount.toStringAsFixed(0)}';

Future<void> callPhone(String phone) async {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return;
  final uri = Uri(scheme: 'tel', path: digits);
  if (await canLaunchUrl(uri)) await launchUrl(uri);
}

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
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguage.locale,
      builder: (context, language, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: isRyanDriveBuild ? 'RYAN DRIVE' : 'RYAN TAXI',
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('so'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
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
      ),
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
    timer = Timer(const Duration(seconds: 2), _openSavedSession);
  }

  Future<void> _openSavedSession() async {
    if (!mounted) return;
    if (AppLanguage.current == null) {
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => const LanguageSelectionScreen(),
      ));
      if (!mounted) return;
    }
    Widget destination = initialEntryScreen();
    final user = auth.currentUser;

    if (user != null) {
      if (user.uid == adminUid) {
        destination = isRyanDriveBuild ? const AdminDashboard() : initialEntryScreen();
        if (!isRyanDriveBuild) await auth.signOut();
      } else if (isRyanDriveBuild) {
        try {
          final driver = await db.collection('drivers').doc(user.uid).get()
              .timeout(const Duration(seconds: 10));
          if (driver.exists) {
            final status = driver.data()?['status']?.toString() ?? 'pending';
            destination = status == 'approved'
                ? DriverHomeScreen(driverId: user.uid)
                : DriverPendingScreen(driverId: user.uid);
          } else {
            await auth.signOut();
            destination = const RyanDriveEntryScreen();
          }
        } catch (_) {
          destination = const RyanDriveEntryScreen();
        }
      } else if (ryanAppMode == 'passenger') {
        final passenger = await db.collection('passengers').doc(user.uid).get();
        destination = passenger.exists ? const CustomerDashboard() : initialEntryScreen();
      } else {
        try {
          final driver = await db.collection('drivers').doc(user.uid).get()
              .timeout(const Duration(seconds: 10));
          if (driver.exists) {
            final status = driver.data()?['status']?.toString() ?? 'pending';
            destination = status == 'approved'
                ? DriverHomeScreen(driverId: user.uid)
                : DriverPendingScreen(driverId: user.uid);
          } else {
            destination = const CustomerDashboard();
          }
        } catch (_) {
          destination = const CustomerDashboard();
        }
      }
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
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


/// Yellow conventional taxi marker used for online drivers on the map.
class TaxiMapMarker extends StatelessWidget {
  const TaxiMapMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            top: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFD400),
                borderRadius: BorderRadius.all(Radius.circular(3)),
                border: Border.fromBorderSide(
                  BorderSide(color: Color(0xFF292929), width: 1.2),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text(
                  'TAXI',
                  style: TextStyle(
                    color: Color(0xFF191919),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Icon(
              Icons.directions_car_filled_rounded,
              color: Color(0xFFFFD400),
              size: 43,
              shadows: [
                Shadow(color: Color(0xCC000000), blurRadius: 3, offset: Offset(0, 2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// PASSENGER ACCESS: NAME + PHONE ONLY (NO PASSWORD / NO SMS OTP)
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final phoneController = TextEditingController();
  final nameController = TextEditingController();
  bool loading = false;

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  String? normalizedPassengerPhone() {
    var digits = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('252')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length < 8 || digits.length > 10) return null;
    return '+252$digits';
  }

  Future<void> continueAsPassenger() async {
    final phone = normalizedPassengerPhone();
    final name = nameController.text.trim();

    if (name.length < 2) {
      message('Fadlan geli magacaaga.');
      return;
    }
    if (phone == null) {
      message('Fadlan geli telefoon sax ah.');
      return;
    }

    setState(() => loading = true);
    try {
      // Keep an existing Firebase session; otherwise create a password-free
      // anonymous session so Firestore rules can still bind data to a UID.
      User? user = auth.currentUser;
      if (user == null) {
        final credential = await auth.signInAnonymously();
        user = credential.user;
      }
      if (user == null) throw Exception('Akoonka rakaabka lama samayn karin.');

      final passengerRef = db.collection('passengers').doc(user.uid);
      final existing = await passengerRef.get();

      await passengerRef.set({
        'uid': user.uid,
        'name': name,
        'phone': phone,
        'authMethod': 'anonymous_phone_name',
        'phoneVerified': false,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const CustomerDashboard()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      var text = e.message ?? 'Gelitaanku wuu fashilmay.';
      if (e.code == 'operation-not-allowed') {
        text = 'Firebase Anonymous Sign-in wali lama hawlgelin. Admin-ku waa inuu ka shido Firebase Authentication.';
      }
      message(text);
    } catch (e) {
      message('Khalad ayaa dhacay: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    nameController.dispose();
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
                const Align(alignment: Alignment.centerRight, child: LanguagePickerButton()),
                const SizedBox(height: 18),
                const Icon(Icons.local_taxi, size: 90, color: green),
                const SizedBox(height: 20),
                const Text(
                  'RYAN TAXI',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  AppLanguage.text(en: 'Enter your name and phone number to continue.', so: 'Geli magacaaga iyo lambarka telefoonka si aad u sii wadato.', ar: 'أدخل اسمك ورقم هاتفك للمتابعة.'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: AppLanguage.text(en: 'Your name', so: 'Magacaaga', ar: 'اسمك'),
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => loading ? null : continueAsPassenger(),
                  decoration: InputDecoration(
                    prefixText: '+252 ',
                    labelText: AppLanguage.text(en: 'Phone number', so: 'Lambarka telefoonka', ar: 'رقم الهاتف'),
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: loading ? null : continueAsPassenger,
                    style: ElevatedButton.styleFrom(backgroundColor: green),
                    child: loading
                        ? const CircularProgressIndicator()
                        : Text(AppLanguage.text(en: 'CONTINUE', so: 'SII WAD', ar: 'متابعة')),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppLanguage.text(en: 'No password, SMS or OTP is required.', so: 'Password, SMS iyo OTP midna looma baahna.', ar: 'لا تحتاج إلى كلمة مرور أو رسالة SMS أو رمز تحقق.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 24),
                if (ryanAppMode == 'combined')
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverLoginScreen())),
                        child: Text(AppLanguage.text(en: 'Driver login', so: 'Darawal - Gal', ar: 'دخول السائق')),
                      ),
                      const Text('|'),
                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLoginScreen())),
                        child: Text(AppLanguage.text(en: 'Admin', so: 'Maamule', ar: 'المسؤول')),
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

// CUSTOMER MAP
class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  final MapController mapController = MapController();

  StreamSubscription<DatabaseEvent>? driverSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? passengerTripSubscription;
  final Map<String, Map<String, dynamic>> onlineDrivers = {};
  LatLng? activeTripPickup;
  LatLng? activeTripDriver;
  String? activeTripDriverId;

  LatLng? passengerLocation;
  LatLng? destinationLocation;
  bool locating = false;
  bool searching = false;
  String? nearestDriverId;
  String selectedVehicle = 'taxi';
  DateTime? scheduledPickupAt;
  String? passengerCityId;
  String? passengerCityName;

  Future<void> choosePickupTime() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: card,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Waqtiga qaadista', style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold,
              )),
            ),
            ListTile(
              leading: const Icon(Icons.flash_on, color: green),
              title: const Text('Hadda'),
              subtitle: const Text('Taxi-ga hadda dalbo'),
              onTap: () => Navigator.pop(sheetContext, 'now'),
            ),
            ListTile(
              leading: const Icon(Icons.schedule, color: green),
              title: const Text('Waqti kale'),
              subtitle: const Text('Dooro maalin iyo saacad (30 maalmood gudahood)'),
              onTap: () => Navigator.pop(sheetContext, 'later'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'now') {
      setState(() => scheduledPickupAt = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waxaad dooratay in hadda laguu dalbo.')),
      );
      return;
    }

    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: scheduledPickupAt ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
      helpText: 'Dooro maalinta qaadista',
      cancelText: 'JOOJI',
      confirmText: 'SII WAD',
    );
    if (!mounted || date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: scheduledPickupAt != null
          ? TimeOfDay.fromDateTime(scheduledPickupAt!)
          : TimeOfDay.fromDateTime(now),
      helpText: 'Dooro saacadda qaadista',
      cancelText: 'JOOJI',
      confirmText: 'XAQIIJI',
    );
    if (!mounted || time == null) return;

    final selected = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (selected.isBefore(now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waqtiga aad dooratay wuu dhaafay.')),
      );
      return;
    }
    if (selected.isAfter(now.add(const Duration(days: 30)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waxaad dooran kartaa ugu badnaan 30 maalmood.')),
      );
      return;
    }
    setState(() => scheduledPickupAt = selected);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Waqtiga qaadista: ${selected.day}/${selected.month}/${selected.year} - ${TimeOfDay.fromDateTime(selected).format(context)}')),
    );
  }

  @override
  void initState() {
    super.initState();
    listenToDrivers();
    _listenToPassengerTrips();
    getPassengerLocation();
  }

  void _listenToPassengerTrips() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    passengerTripSubscription = db.collection('trips')
        .where('passengerUid', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
      final activeDocs = snapshot.docs.where((doc) =>
          ['accepted', 'arrived', 'ongoing'].contains(doc.data()['status']))
          .toList();
      if (activeDocs.isEmpty) {
        if (mounted) {
          setState(() {
            activeTripPickup = null;
            activeTripDriver = null;
            activeTripDriverId = null;
          });
        }
        return;
      }
      final trip = activeDocs.first.data();
      final pickupLat = trip['pickupLatitude'];
      final pickupLng = trip['pickupLongitude'];
      if (pickupLat is! num || pickupLng is! num) return;
      final driverLat = trip['lastLatitude'];
      final driverLng = trip['lastLongitude'];
      final driverId = trip['driverId']?.toString();
      final liveDriver = driverId == null ? null : onlineDrivers[driverId];
      final liveLat = liveDriver?['latitude'];
      final liveLng = liveDriver?['longitude'];
      final driverPoint = driverLat is num && driverLng is num
          ? LatLng(driverLat.toDouble(), driverLng.toDouble())
          : liveLat is num && liveLng is num
              ? LatLng(liveLat.toDouble(), liveLng.toDouble())
              : null;
      if (!mounted) return;
      setState(() {
        activeTripPickup = LatLng(pickupLat.toDouble(), pickupLng.toDouble());
        activeTripDriver = driverPoint;
        activeTripDriverId = driverId;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _zoomToPassengerTrip();
      });
    }, onError: (error) {
      debugPrint('RYAN TAXI passenger trip map listener: $error');
    });
  }

  void _zoomToPassengerTrip() {
    final pickup = activeTripPickup;
    if (pickup == null) return;
    final driver = activeTripDriver;
    try {
      if (driver == null) {
        mapController.move(pickup, 16);
      } else {
        mapController.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([pickup, driver]),
          padding: const EdgeInsets.fromLTRB(90, 120, 90, 300),
          maxZoom: 16,
        ));
      }
    } catch (error) {
      debugPrint('RYAN TAXI passenger map camera: $error');
    }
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
      // Ask the passenger for foreground location access as soon as the
      // passenger dashboard opens, before checking whether GPS is switched on.
      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          permission == LocationPermission.deniedForever
              ? 'Oggolaanshaha GPS-ka waa la diiday. Ka fur Settings-ka telefoonka oo u oggolow RYAN TAXI inuu isticmaalo goobta.'
              : 'Oggolaanshaha GPS-ka lama helin.',
        );
      }

      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Oggolaanshaha waa la helay. Hadda daar GPS-ka telefoonka.');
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
      try {
        final area = await findServiceArea(position.latitude, position.longitude);
        if (mounted) {
          setState(() {
            passengerCityId = area?['id']?.toString();
            passengerCityName = area?['name']?.toString();
          });
        }
      } catch (_) {
        if (mounted) setState(() { passengerCityId = null; passengerCityName = null; });
      }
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

    if (passengerCityId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goobtaadu kuma jirto magaalo adeegga RYAN TAXI ka furan yahay.')),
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
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final entry in onlineDrivers.entries) {
        if (entry.value['vehicleType']?.toString() != selectedVehicle) continue;
        if (entry.value['cityId']?.toString() != passengerCityId) continue;
        final updatedAt = entry.value['updatedAt'];
        if (updatedAt is! num || nowMs - updatedAt.toInt() > 120000) continue;
        final latValue = entry.value['latitude'];
        final lngValue = entry.value['longitude'];
        if (latValue is! num || lngValue is! num) continue;
        final lat = latValue.toDouble();
        final lng = lngValue.toDouble();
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

      if (nearestId == null) {
        throw Exception(selectedVehicle == 'taxi'
            ? 'Ma jiro darawal TAXI ah oo ONLINE ah hadda.'
            : 'Ma jiro darawal BAJAAJ ah oo ONLINE ah hadda.');
      }
      final passenger = auth.currentUser;
      if (passenger == null) throw Exception('Fadlan marka hore gal.');

      final existingTrips = await db.collection('trips')
          .where('passengerUid', isEqualTo: passenger.uid)
          .get();
      final hasActiveTrip = existingTrips.docs.any((doc) =>
          ['requested', 'accepted', 'arrived', 'ongoing'].contains(doc.data()['status']));
      if (hasActiveTrip) {
        throw Exception('Waxaad hore u leedahay dalab ama safar socda.');
      }

      final passengerDoc = await db.collection('passengers').doc(passenger.uid).get();
      final passengerData = passengerDoc.data() ?? <String, dynamic>{};
      final passengerPhone = passengerData['phone']?.toString() ?? '';
      final passengerName = passengerData['name']?.toString() ?? 'Rakaab';

      // Passenger clients are intentionally not allowed to read private
      // drivers/{uid} profiles. Firestore Rules validate that the selected
      // driver is still approved, online, and assigned to this city at create.
      // The driver fills in their name and phone when accepting the request.
      final selectedDriver = onlineDrivers[nearestId];
      if (selectedDriver == null ||
          selectedDriver['vehicleType']?.toString() != selectedVehicle ||
          selectedDriver['cityId']?.toString() != passengerCityId) {
        throw Exception('Darawalkii wuu offline noqday. Mar kale isku day.');
      }
      const driverName = '';
      const driverPhone = '';
      final cityFareDoc = await db.collection('serviceAreas').doc(passengerCityId!).get();
      final cityFareData = cityFareDoc.data() ?? <String, dynamic>{};
      final cityFarePerKm = cityFareData['farePerKm'];
      final cityWaitingPerMinute = cityFareData['waitingPerMinute'];
      if (cityFarePerKm is! num || cityFarePerKm <= 0 ||
          cityWaitingPerMinute is! num || cityWaitingPerMinute < 0) {
        throw Exception('Qiimaha magaalada wali ma dhammaystirna. La xiriir maamulka.');
      }

      final trip = await db.collection('trips').add({
        'passengerUid': passenger.uid,
        'passengerName': passengerName,
        'passengerPhone': passengerPhone,
        'driverId': nearestId,
        'driverName': driverName,
        'driverPhone': driverPhone,
        'vehicleType': selectedVehicle,
        'cityId': passengerCityId,
        'cityName': passengerCityName,
        'farePerKm': cityFarePerKm,
        'waitingRatePerMinute': cityWaitingPerMinute,
        'pickupScheduledAt': scheduledPickupAt == null
            ? null
            : Timestamp.fromDate(scheduledPickupAt!),
        'pickupLatitude': passengerLocation!.latitude,
        'pickupLongitude': passengerLocation!.longitude,
        'status': 'requested',
        'requestedAt': FieldValue.serverTimestamp(),
      });

      // Ask the Cloudflare Worker to send the driver's trip notification.
      // A push failure must not undo a successfully-created trip.
      try {
        final idToken = await passenger.getIdToken();
        if (idToken == null || idToken.isEmpty) {
          throw Exception('Firebase login token lama helin.');
        }
        final pushResponse = await http.post(
          Uri.parse('https://ryan-taxi-push.cabdihakiimjaamac112.workers.dev'),
          headers: {
            'Authorization': 'Bearer $idToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'tripId': trip.id}),
        ).timeout(const Duration(seconds: 15));
        if (pushResponse.statusCode != 200) {
          debugPrint('RYAN TAXI push request failed: ${pushResponse.statusCode} ${pushResponse.body}');
        }
      } catch (pushError) {
        debugPrint('RYAN TAXI push request error: $pushError');
      }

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

    final visibleDrivers = nearestDriverId == null
        ? onlineDrivers.entries
        : onlineDrivers.entries.where((entry) => entry.key == nearestDriverId);
    for (final entry in visibleDrivers) {
      final data = entry.value;
      final lat = (data['latitude'] as num).toDouble();
      final lng = (data['longitude'] as num).toDouble();

      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 55,
          height: 55,
          child: data['vehicleType']?.toString() == 'bajaj'
              ? const Icon(Icons.electric_rickshaw, color: Colors.yellow, size: 38)
              : const TaxiMapMarker(),
        ),
      );
    }

    return markers;
  }

  Future<void> _cancelRequestedTrip(String tripId) async {
    try {
      await db.runTransaction((transaction) async {
        final ref = db.collection('trips').doc(tripId);
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (!snapshot.exists || data == null ||
            data['passengerUid'] != auth.currentUser?.uid ||
            data['status'] != 'requested') {
          throw Exception('Dalabkan mar dambe lama joojin karo.');
        }
        transaction.update(ref, {
          'status': 'cancelled',
          'cancelledBy': 'passenger',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dalabka lama joojin: $e')),
        );
      }
    }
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
    passengerTripSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: passengerLocation ?? hargeisaCenter,
                  initialZoom: 13,
                  minZoom: 10,
                  maxZoom: 18,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}?access_token=$mapboxAccessToken',
                    userAgentPackageName: 'com.ryantaxi.ryan_taxi',
                  ),
                  MarkerLayer(markers: buildMarkers()),
                  RichAttributionWidget(
                    attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8, left: 16, right: 12,
              child: Row(children: [
                const Expanded(child: Text('RYAN TAXI', style: TextStyle(
                  color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                ))),
                IconButton(
                  tooltip: 'Change language',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const LanguageSelectionScreen(),
                  )),
                  icon: const Icon(Icons.language, color: Colors.white),
                ),
                IconButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (c) => AlertDialog(
                      backgroundColor: card,
                      title: const Text('Ogeysiisyada RYAN TAXI'),
                      content: const SizedBox(width: 320, child: SingleChildScrollView(child: NoticeFeed())),
                      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('XIR'))],
                    ),
                  ),
                  icon: const Icon(Icons.notifications_none, color: Colors.white),
                ),
                PopupMenuButton<String>(
                  color: card,
                  onSelected: (v) {
                    if (v == 'logout') logout();
                    if (v == 'location' && !locating) getPassengerLocation();
                  },
                  itemBuilder: (c) => const [
                    PopupMenuItem(value: 'location', child: Text('Cusboonaysii goobta')),
                    PopupMenuItem(value: 'logout', child: Text('Ka bax')),
                  ],
                ),
              ]),
            ),
            Positioned(
              top: 58, left: 16, right: 16,
              child: Row(children: [
                Expanded(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xE6191919),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(children: [
                    Icon(
                      passengerLocation == null ? Icons.location_searching : Icons.my_location,
                      color: passengerLocation == null ? Colors.orangeAccent : green,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          passengerLocation == null ? 'GOOBTA GPS-KA' : (passengerCityName ?? 'GOOBTAADA'),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          passengerLocation == null
                              ? (locating ? 'Goobtaada ayaa la raadinayaa...' : 'Daar GPS-ka si laguu helo')
                              : 'Goobtaada hadda ayaa qaadis ahaan loo adeegsanayaa',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                      ],
                    )),
                  ]),
                )),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xE6191919),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: green.withOpacity(0.55)),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      onlineDrivers.values.where((d) =>
                        passengerCityId == null || d['cityId']?.toString() == passengerCityId
                      ).length.toString(),
                      style: const TextStyle(color: green, fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    const Text('DARAWAL', style: TextStyle(color: Colors.white70, fontSize: 8, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ),
            Positioned(
              right: 14, bottom: screen.height * 0.46,
              child: Material(
                color: Colors.white, shape: const CircleBorder(),
                child: IconButton(
                  onPressed: locating ? null : getPassengerLocation,
                  icon: locating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location, color: Color(0xFF263238)),
                ),
              ),
            ),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('trips')
                  .where('passengerUid', isEqualTo: auth.currentUser?.uid ?? '')
                  .snapshots(),
              builder: (context, tripSnapshot) {
                final tripDocs = [...(tripSnapshot.data?.docs ?? [])];
                tripDocs.sort((a, b) {
                  final at = a.data()['requestedAt'];
                  final bt = b.data()['requestedAt'];
                  final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
                  final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
                  return bm.compareTo(am);
                });
                final activeDoc = tripDocs.cast<QueryDocumentSnapshot<Map<String, dynamic>>?>().firstWhere(
                  (doc) => doc != null &&
                      ['requested', 'accepted', 'arrived', 'ongoing'].contains(doc.data()['status']),
                  orElse: () => null,
                );
                final activeStatus = activeDoc?.data()['status']?.toString();
                final hasActiveTrip = activeDoc != null;
                return DraggableScrollableSheet(
              initialChildSize: activeStatus == 'requested' ? 0.52 : 0.45,
              minChildSize: 0.40,
              maxChildSize: 0.76,
              snap: true,
              snapSizes: const [0.52, 0.76],
              builder: (c, controller) => Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF191919),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                  boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 14)],
                ),
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                  children: [
                    Center(child: Container(
                      width: 42, height: 5,
                      decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(10)),
                    )),
                    const SizedBox(height: 10),
                    if (activeStatus == 'requested') ...[
                      const SizedBox(height: 22),
                      const Text(
                        'Looking for a nearby driver',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: List.generate(4, (index) => Expanded(
                          child: Container(
                            height: 10,
                            margin: EdgeInsets.only(right: index == 3 ? 0 : 10),
                            decoration: BoxDecoration(
                              color: index == 0 ? green : const Color(0xFFB8E8C8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        )),
                      ),
                      const SizedBox(height: 58),
                      const Center(
                        child: Icon(Icons.directions_car_filled_rounded, size: 94, color: Colors.white),
                      ),
                      const SizedBox(height: 48),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ElevatedButton(
                          onPressed: activeDoc == null ? null : () => _cancelRequestedTrip(activeDoc.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE91E4D),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                          ),
                          child: const Text('Cancel trip', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                    if (!hasActiveTrip) ...[
                    const Center(child: Text('Dooro gaadhiga aad rabto',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700))),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _vehicleChoice(
                            title: 'RYAN TAXI',
                            icon: Icons.local_taxi,
                            selected: selectedVehicle == 'taxi',
                            onTap: () => setState(() => selectedVehicle = 'taxi'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _vehicleChoice(
                            title: 'BAJAAJ',
                            icon: Icons.electric_rickshaw,
                            selected: selectedVehicle == 'bajaj',
                            onTap: () => setState(() => selectedVehicle = 'bajaj'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: searching ? null : searchNearestDriver,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green, foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          ),
                          child: searching
                            ? const SizedBox(width: 24, height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(selectedVehicle == 'taxi' ? 'DALBO TAXI' : 'DALBO BAJAAJ',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        ),
                      )),
                      const SizedBox(width: 12),
                      Container(
                        width: 56, height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 1.5),
                        ),
                        child: IconButton(
                          tooltip: 'Dooro waqtiga qaadista',
                          onPressed: choosePickupTime,
                          icon: const Icon(Icons.access_time, color: green, size: 25),
                        ),
                      ),
                    ]),
                    if (scheduledPickupAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Waqtiga qaadista: ' + scheduledPickupAt!.toLocal().toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                    ],
                    if (auth.currentUser != null) ...[
                      const SizedBox(height: 10),
                      PassengerTripStatus(passengerId: auth.currentUser!.uid),
                      const SizedBox(height: 14),
                      TripHistoryPanel(uid: auth.currentUser!.uid, forDriver: false),
                    ],
                  ],
                ),
              ),
            );
              },
            ),
          ],
        ),
      ),
    );
  }
}
Widget _vehicleChoice({
  required String title,
  required IconData icon,
  required bool selected,
  required VoidCallback onTap,
}) {
  return AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    decoration: BoxDecoration(
      color: selected ? green : const Color(0xEE263238),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: selected ? Colors.white70 : Colors.white12,
        width: selected ? 1.5 : 1,
      ),
      boxShadow: selected
          ? [BoxShadow(color: green.withOpacity(0.22), blurRadius: 12, spreadRadius: 1)]
          : const [],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 30),
              const SizedBox(height: 7),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> sendPassengerSos(
  BuildContext context,
  Map<String, dynamic> trip,
  String tripId,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: card,
      title: const Text('GARGAAR DEGDEG AH'),
      content: const Text(
        'Ma hubtaa inaad SOS u dirayso maamulka RYAN TAXI? '
        'Goobtaada GPS ayaa lala wadaagayaa maamulka.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('JOOJI'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('DIR SOS'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Daar GPS-ka telefoonka si SOS loo diro.');
    }
    var permission = await Geolocator.checkPermission();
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
    final uid = auth.currentUser?.uid;
    if (uid == null) throw Exception('Fadlan dib u gal app-ka.');

    await db.collection('safetyAlerts').add({
      'passengerUid': uid,
      'senderRole': 'passenger',
      'senderName': trip['passengerName']?.toString() ?? 'Rakaab',
      'passengerPhone': trip['passengerPhone']?.toString() ?? '',
      'tripId': tripId,
      'driverId': trip['driverId']?.toString() ?? '',
      'driverName': trip['driverName']?.toString() ?? '',
      'latitude': position.latitude,
      'longitude': position.longitude,
      'status': 'open',
      'type': 'sos',
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SOS waa la diray. Maamulka ayaa helay goobtaada.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('SOS lama diri karin: $e')),
      );
    }
  }
}

class TripHistoryPanel extends StatefulWidget {
  final String uid;
  final bool forDriver;

  const TripHistoryPanel({super.key, required this.uid, required this.forDriver});

  @override
  State<TripHistoryPanel> createState() => _TripHistoryPanelState();
}

class _TripHistoryPanelState extends State<TripHistoryPanel> {
  String _period = 'day';

  String _statusLabel(String status) {
    switch (status) {
      case 'requested': return 'Dalab la diray';
      case 'accepted': return 'Darawal jidka ayuu ku jiraa';
      case 'arrived': return 'Darawalku goobta ayuu joogaa';
      case 'ongoing': return 'Safarku socdaa';
      case 'completed': return 'Safar dhammaaday';
      case 'cancelled': return 'Safar la joojiyey';
      default: return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'completed': return green;
      case 'ongoing':
      case 'arrived':
      case 'accepted': return Colors.lightBlueAccent;
      case 'cancelled': return Colors.orangeAccent;
      default: return Colors.white70;
    }
  }

  DateTime? _tripDate(Map<String, dynamic> data) {
    // Completed driver work belongs to the period in which the trip ended,
    // not the day it was requested. Open/cancelled trips retain request time.
    final isCompleted = data['status']?.toString() == 'completed';
    final value = isCompleted
        ? (data['endedAt'] ?? data['requestedAt'] ?? data['createdAt'])
        : (data['requestedAt'] ?? data['createdAt'] ?? data['endedAt']);
    return value is Timestamp ? value.toDate().toLocal() : null;
  }

  String _dateLabel(Map<String, dynamic> data) {
    final date = _tripDate(data);
    if (date == null) return 'Waqtiga lama hayo';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${day}/${month}/${date.year} • ${hour}:${minute}';
  }

  Widget _panel(String title, Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF142235),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Colors.white10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(
          color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
        const SizedBox(height: 13),
        child,
      ],
    ),
  );

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  Widget _tripCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final status = data['status']?.toString() ?? 'unknown';
    final distance = data['distanceMeters'] is num
        ? ((data['distanceMeters'] as num).toDouble() / 1000).toStringAsFixed(2)
        : '0.00';
    final fare = data['fareSLSH'] is num
        ? money(data['fareSLSH'] as num)
        : 'Qiime lama diiwaangelin';
    final counterpart = widget.forDriver
        ? (data['passengerName']?.toString() ?? 'Rakaab')
        : (data['driverName']?.toString().isNotEmpty == true
            ? data['driverName'].toString()
            : 'Darawal wali lama qoondeyn');
    final phone = widget.forDriver
        ? (data['passengerPhone']?.toString() ?? '')
        : (data['driverPhone']?.toString() ?? '');
    final city = data['cityName']?.toString() ?? '';
    final vehicle = data['vehicleType']?.toString() == 'bajaj'
        ? 'BAJAAJ' : 'TAXI';

    return Card(
      color: const Color(0xFF1A2B3E),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        leading: CircleAvatar(
          backgroundColor: _statusColor(status).withOpacity(0.15),
          child: Icon(
            status == 'completed' ? Icons.check_circle
                : status == 'cancelled' ? Icons.cancel
                : Icons.local_taxi,
            color: _statusColor(status),
          ),
        ),
        title: Text(counterpart, style: const TextStyle(
          color: Colors.white, fontWeight: FontWeight.w800)),
        subtitle: Text([
          _statusLabel(status),
          _dateLabel(data),
          if (phone.isNotEmpty) phone,
          if (city.isNotEmpty) city,
          '${vehicle} • ${distance} KM',
        ].join('\n'), style: const TextStyle(
          color: Colors.white60, height: 1.45, fontSize: 12)),
        trailing: Text(fare, textAlign: TextAlign.end, style: const TextStyle(
          color: green, fontWeight: FontWeight.w800, fontSize: 12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Driver history is read from the driver's own trips only. Filtering is
    // done locally so Day/Week/Month does not depend on a composite index.
    final query = widget.forDriver
        ? db.collection('trips').where('driverId', isEqualTo: widget.uid)
        : db.collection('trips').where('passengerUid', isEqualTo: widget.uid).limit(50);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _panel('TAARIIKHDA SAFARRADA',
            Text('Taariikhda lama soo qaadi karo: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return _panel('TAARIIKHDA SAFARRADA',
            const Center(child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(),
            )));
        }

        final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
            snapshot.data?.docs.toList() ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        docs.sort((a, b) {
          final at = _tripDate(a.data())?.millisecondsSinceEpoch ?? 0;
          final bt = _tripDate(b.data())?.millisecondsSinceEpoch ?? 0;
          return bt.compareTo(at);
        });

        if (docs.isEmpty) {
          return _panel('TAARIIKHDA SAFARRADA',
            const EmptyText('Weli safar taariikhda ku jira ma jiro.'));
        }

        // Keep passenger history unchanged; the new reporting periods apply
        // to the driver's own work history.
        if (!widget.forDriver) {
          return _panel('TAARIIKHDA SAFARRADA',
            Column(children: docs.map((doc) => _tripCard(doc)).toList()));
        }

        final today = _dateOnly(DateTime.now());
        final startDate = switch (_period) {
          'week' => today.subtract(const Duration(days: 6)),
          'month' => today.subtract(const Duration(days: 29)),
          _ => today,
        };

        final filtered = docs.where((doc) {
          final date = _tripDate(doc.data());
          if (date == null) return false;
          final day = _dateOnly(date);
          return !day.isBefore(startDate) && !day.isAfter(today);
        }).toList();

        final completed = filtered.where((doc) =>
            doc.data()['status']?.toString() == 'completed').toList();
        final totalFare = completed.fold<num>(0, (sum, doc) =>
            sum + ((doc.data()['fareSLSH'] as num?) ?? 0));
        final totalDistance = completed.fold<double>(0, (sum, doc) =>
            sum + (((doc.data()['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000));

        final grouped = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
        for (final doc in filtered) {
          final date = _tripDate(doc.data());
          if (date == null) continue;
          final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          grouped.putIfAbsent(key, () => []).add(doc);
        }
        final dayKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

        final periodTitle = switch (_period) {
          'week' => 'TODDOBAADKII U DAMBEEYEY (7 MAALMOOD)',
          'month' => 'BIL-KII U DAMBEEYEY (30 MAALMOOD)',
          _ => 'MAANTA',
        };

        return _panel('TAARIIKHDA SAFARRADA DARAWALKA', Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'day', label: Text('Day'), icon: Icon(Icons.today)),
                ButtonSegment(value: 'week', label: Text('Week'), icon: Icon(Icons.date_range)),
                ButtonSegment(value: 'month', label: Text('Month'), icon: Icon(Icons.calendar_month)),
              ],
              selected: {_period},
              onSelectionChanged: (selection) =>
                  setState(() => _period = selection.first),
              showSelectedIcon: false,
            ),
            const SizedBox(height: 14),
            Text(periodTitle, style: const TextStyle(
              color: green, fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _historyMetric(
                'Safarro dhammaaday', '${completed.length}', Icons.check_circle_outline)),
              const SizedBox(width: 7),
              Expanded(child: _historyMetric(
                'Masaafad', '${totalDistance.toStringAsFixed(1)} KM', Icons.route)),
            ]),
            const SizedBox(height: 7),
            _historyMetric('Dakhliga safarrada dhammaaday',
              money(totalFare), Icons.payments_outlined),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              const EmptyText('Muddadan wax safar ah lagama helin.')
            else
              ...dayKeys.map((key) {
                final date = _tripDate(grouped[key]!.first.data())!;
                final label = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 9, bottom: 5),
                      child: Text(label, style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w900)),
                    ),
                    ...grouped[key]!.map(_tripCard),
                  ],
                );
              }),
          ],
        ));
      },
    );
  }

  Widget _historyMetric(String label, String value, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2B3E),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(children: [
        Icon(icon, color: green, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
            const SizedBox(height: 3),
            Text(value, style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          ],
        )),
      ]),
    );
  }
}

class PassengerTripStatus extends StatefulWidget {
  final String passengerId;
  const PassengerTripStatus({super.key, required this.passengerId});

  @override
  State<PassengerTripStatus> createState() => _PassengerTripStatusState();
}

class _PassengerTripStatusState extends State<PassengerTripStatus> {
  String? _shownCompletedTripId;
  String? _dismissedCompletedTripId;

  Future<void> _showCompletedSummary(
    BuildContext context,
    Map<String, dynamic> trip,
    double pointsBalance,
    String tripId,
  ) async {
    final km = (((trip['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000)
        .toStringAsFixed(2);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF191919),
        title: const Text('Macmiil safar kaagu wuu dhammaaday',
          textAlign: TextAlign.center,
          style: TextStyle(color: green, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Masaafada lagu qaaday: $km KM'),
            const SizedBox(height: 8),
            Text('Lacagta safarka: ${money((trip['distanceFareSLSH'] as num?) ?? 0)}'),
            const SizedBox(height: 8),
            Text('Lacagta sugitaanka: ${money((trip['waitingFareSLSH'] as num?) ?? 0)}'),
            const SizedBox(height: 8),
            Text('Lacagta guud: ${money((trip['fareSLSH'] as num?) ?? 0)}'),
            const SizedBox(height: 8),
            Text('Dhibcaha aad heshay: ${pointsBalance.toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(backgroundColor: green),
              child: const Text('OK'),
            )),
        ],
      ),
    );
    await _showDriverRating(context, trip, tripId);
  }

  Future<void> _showDriverRating(
    BuildContext context,
    Map<String, dynamic> trip,
    String tripId,
  ) async {
    final driverId = trip['driverId']?.toString() ?? '';
    if (driverId.isEmpty) {
      if (mounted) setState(() => _dismissedCompletedTripId = tripId);
      return;
    }

    final ratingRef = db.collection('tripRatings').doc(tripId);
    try {
      final existing = await ratingRef.get();
      if (existing.exists) {
        if (mounted) setState(() => _dismissedCompletedTripId = tripId);
        return;
      }
    } catch (_) {
      // Firestore rules remain authoritative when the passenger submits.
    }

    var selectedRating = 5;
    final commentController = TextEditingController();
    final submit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF191919),
          title: const Text(
            'QIIMEE ADEEGGA DARAWALKA',
            textAlign: TextAlign.center,
            style: TextStyle(color: green, fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Sidee ayuu darawalku kuula dhaqmay?'),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  onPressed: () => setDialogState(() => selectedRating = index + 1),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  constraints: const BoxConstraints(minWidth: 36),
                  icon: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                )),
              ),
              TextField(
                controller: commentController,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Faallo kooban (ikhtiyaari)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('HADDA KA BOOD'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(backgroundColor: green),
              child: const Text('DIR QIIMEYNTA'),
            ),
          ],
        ),
      ),
    );

    try {
      if (submit == true) {
        await ratingRef.set({
          'tripId': tripId,
          'passengerUid': widget.passengerId,
          'driverId': driverId,
          'rating': selectedRating,
          'comment': commentController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Mahadsanid. Qiimeyntaada waa la diiwaangeliyey.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Qiimeynta lama kaydin: $e')),
        );
      }
    } finally {
      commentController.dispose();
      if (mounted) setState(() => _dismissedCompletedTripId = tripId);
    }
  }

  Future<void> cancelRequest(BuildContext context, String tripId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ka noqo dalabka?'),
        content: const Text('Ma hubtaa inaad joojinayso dalabka gaadhiga?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('MAYA'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('HAA, KA NOQO'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await db.runTransaction((transaction) async {
        final ref = db.collection('trips').doc(tripId);
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (!snapshot.exists || data == null ||
            data['passengerUid'] != widget.passengerId ||
            data['status'] != 'requested') {
          throw Exception('Dalabkan mar dambe lama joojin karo.');
        }
        transaction.update(ref, {
          'status': 'cancelled',
          'cancelledBy': 'passenger',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dalabka waad ka noqotay.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dalabka lama joojin: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('trips')
          .where('passengerUid', isEqualTo: widget.passengerId)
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
        if (status == 'completed') {
          final tripId = docs.first.id;
          if (_dismissedCompletedTripId == tripId) return const SizedBox.shrink();
          if (_shownCompletedTripId != tripId) {
            _shownCompletedTripId = tripId;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _showCompletedSummary(context, trip, pointsBalance, tripId);
            });
          }
          return const SizedBox.shrink();
        }
        final hasPickup = trip['pickupLatitude'] is num &&
            trip['pickupLongitude'] is num;
        final pickup = LatLng(
          (trip['pickupLatitude'] as num?)?.toDouble() ?? 0,
          (trip['pickupLongitude'] as num?)?.toDouble() ?? 0,
        );
        final driverLat = (trip['lastLatitude'] as num?)?.toDouble();
        final driverLng = (trip['lastLongitude'] as num?)?.toDouble();
        final hasDriverLocation = driverLat != null && driverLng != null;
        final driverPoint = hasDriverLocation
            ? LatLng(driverLat, driverLng)
            : pickup;
        return Card(
          color: card,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, textAlign: TextAlign.center),
                if ((status == 'accepted' || status == 'arrived' || status == 'ongoing') &&
                    hasPickup) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 210,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(
                              (pickup.latitude + driverPoint.latitude) / 2,
                              (pickup.longitude + driverPoint.longitude) / 2,
                            ),
                            initialZoom: 13,
                            minZoom: 10,
                            maxZoom: 18,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}?access_token=$mapboxAccessToken',
                              userAgentPackageName: 'com.ryantaxi.ryan_taxi',
                            ),
                            if (hasDriverLocation)
                              PolylineLayer(polylines: [
                                Polyline(points: [pickup, driverPoint], strokeWidth: 4, color: green),
                              ]),
                            MarkerLayer(markers: [
                              Marker(
                                point: pickup,
                                width: 42,
                                height: 42,
                                child: const Icon(Icons.person_pin_circle,
                                  color: Colors.blue, size: 38),
                              ),
                              if (hasDriverLocation)
                                Marker(
                                  point: driverPoint,
                                  width: 42,
                                  height: 42,
                                  child: const Icon(Icons.local_taxi,
                                    color: green, size: 34),
                                ),
                            ]),
                            RichAttributionWidget(
                              attributions: [
                                TextSourceAttribution('© OpenStreetMap contributors'),
                              ],
                            ),
                          ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (hasDriverLocation)
                    Text(
                      'Masaafada darawalka iyo rakaabka: ${Geolocator.distanceBetween(pickup.latitude, pickup.longitude, driverPoint.latitude, driverPoint.longitude).toStringAsFixed(0)} mitir',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: green, fontWeight: FontWeight.bold),
                    ),
                  Text(
                    status == 'ongoing'
                        ? 'Goobta darawalka iyo dhaqdhaqaaqiisa GPS ayaa la cusboonaysiinayaa.'
                        : 'Goobta darawalka ayaa khariidadda ka muuqata.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  const Divider(),
                  Card(
                    color: Colors.white,
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DARAWALKA KU QAADAYA',
                            style: TextStyle(
                              color: Color(0xFF263238),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 34,
                                backgroundColor: const Color(0xFFE8ECEF),
                                child: (trip['driverPhotoUrl']?.toString().isNotEmpty == true)
                                    ? ClipOval(child: AuthenticatedDriverImage(
                                        url: trip['driverPhotoUrl'].toString(), width: 68, height: 68, fit: BoxFit.cover,
                                      ))
                                    : const Icon(Icons.person, color: Color(0xFF607D8B), size: 36),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      trip['driverName']?.toString().isNotEmpty == true
                                          ? trip['driverName'].toString()
                                          : 'Darawal RYAN TAXI',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF191919),
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      trip['vehicleType'] == 'bajaj' ? 'BAJAAJ' : 'TAXI',
                                      style: const TextStyle(
                                        color: Color(0xFF52616B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if ((trip['driverPhone'] ?? '').toString().isNotEmpty)
                                      Text(
                                        trip['driverPhone'].toString(),
                                        style: const TextStyle(
                                          color: Color(0xFF52616B),
                                          fontSize: 13,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    trip['driverPlate']?.toString().isNotEmpty == true
                                        ? trip['driverPlate'].toString()
                                        : '—',
                                    style: const TextStyle(
                                      color: Color(0xFF191919),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 100,
                                    child: Text(
                                      trip['driverVehicle']?.toString().isNotEmpty == true
                                          ? trip['driverVehicle'].toString()
                                          : 'Gaadhi',
                                      textAlign: TextAlign.end,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF52616B),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: (trip['driverPhone'] ?? '').toString().isEmpty
                                      ? null
                                      : () => launchUrl(
                                            Uri(
                                              scheme: 'sms',
                                              path: trip['driverPhone'].toString(),
                                            ),
                                          ),
                                  icon: const Icon(Icons.message_outlined, size: 18),
                                  label: const Text('FARIIN'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF263238),
                                    side: const BorderSide(color: Color(0xFFD7DDE1)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: (trip['driverPhone'] ?? '').toString().isEmpty
                                      ? null
                                      : () => callPhone(trip['driverPhone'].toString()),
                                  icon: const Icon(Icons.call, size: 18),
                                  label: const Text('WAC'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: green,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (status == 'accepted' || status == 'arrived' || status == 'ongoing') ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => sendPassengerSos(
                      context,
                      trip,
                      docs.first.id,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: const Icon(Icons.sos),
                    label: const Text(
                      'SOS - GARGAAR DEGDEG AH',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
                if (status == 'arrived') ...[
                  const Divider(),
                  const Text('DARAWALKU WUU SOO GAADHAY GOOBTAADA',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: green, fontWeight: FontWeight.w900)),
                  const Text('Fadlan la xiriir darawalka oo u diyaar garow safarka.',
                    textAlign: TextAlign.center),
                ],
                if (status == 'ongoing') ...[
                  const Divider(),
                  Text('Sugitaan: ${trip['waitingStatus'] == 'active' ? 'WAA SOCDAA' : trip['waitingStatus'] == 'requested' ? 'CODSIGAAGA WAA LA DIRAY' : 'MA JIRO'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: green)),
                  if (trip['waitingStatus'] == 'active')
                    Text('Lacagta sugitaanka ee la ururiyey: ${money((trip['waitingFareSLSH'] as num?) ?? 0)}'),
                  if (trip['waitingStatus'] != 'active' && trip['waitingStatus'] != 'requested')
                    ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          await db.collection('trips').doc(docs.first.id).update({
                            'waitingStatus': 'requested',
                            'waitingRequestedAt': FieldValue.serverTimestamp(),
                          });
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Codsiga sugitaanka lama dirin: $e')));
                        }
                      },
                      icon: const Icon(Icons.hourglass_top),
                      label: const Text('CODSO SUGITAAN'),
                    ),
                ],
                if (status == 'completed') ...[
                  const Divider(),
                  Text('Masaafada: ${(((trip['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2)} KM'),
                  Text('Lacagta sugitaanka: ${money((trip['waitingFareSLSH'] as num?) ?? 0)}'),
                  Text('Lacagta guud: ${money((trip['fareSLSH'] as num?) ?? 0)}'),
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

// RYAN DRIVE entry point: driver and authorized administrator access only.
class RyanDriveEntryScreen extends StatelessWidget {
  const RyanDriveEntryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Align(alignment: Alignment.centerRight, child: LanguagePickerButton()),
                const Icon(Icons.directions_car_filled_rounded, color: green, size: 86),
                const SizedBox(height: 18),
                const Text('RYAN DRIVE', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text(AppLanguage.text(en: 'RYAN TAXI drivers and administration', so: 'Darawalka iyo maamulka RYAN TAXI', ar: 'سائقو وإدارة RYAN TAXI'), textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 34),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverLoginScreen())),
                    icon: const Icon(Icons.directions_car_filled_rounded),
                    label: Text(AppLanguage.text(en: 'DRIVER LOGIN', so: 'DARAWAL - GAL', ar: 'دخول السائق')),
                    style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.white),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverSelfRegistrationScreen())),
                  child: Text(AppLanguage.text(en: 'NEW DRIVER? SIGN UP', so: 'DARAWAL CUSUB? SIGN UP', ar: 'سائق جديد؟ سجّل الآن')),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLoginScreen())),
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: Text(AppLanguage.text(en: 'ADMIN LOGIN', so: 'MAAMULE - GAL', ar: 'دخول المسؤول')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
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
      final driverData = profile.data() ?? <String, dynamic>{};
      final driverStatus = driverData['status']?.toString() ?? 'pending';
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => driverStatus == 'approved'
              ? DriverHomeScreen(driverId: user.uid)
              : DriverPendingScreen(driverId: user.uid),
        ),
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
                        : const Text('LOGIN'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: loading ? null : () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DriverSelfRegistrationScreen())),
                  child: const Text('SIGN UP — IS DIIWAANGELI'),
                ),

              ],
            ),
          ),
        ),
      );
}
 
// DRIVER SELF-REGISTRATION
class DriverSelfRegistrationScreen extends StatefulWidget {
  const DriverSelfRegistrationScreen({super.key});
  @override
  State<DriverSelfRegistrationScreen> createState() => _DriverSelfRegistrationScreenState();
}

class _DriverSelfRegistrationScreenState extends State<DriverSelfRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final first = TextEditingController(), second = TextEditingController(), third = TextEditingController();
  final phone = TextEditingController(), password = TextEditingController();
  final vehicle = TextEditingController(), color = TextEditingController(), plate = TextEditingController();
  final bookId = TextEditingController(), licenceId = TextEditingController(), identityId = TextEditingController();
  final picker = ImagePicker();
  XFile? profilePhoto, bookPhoto, licencePhoto, identityPhoto;
  String cityId = 'hargeisa', gender = 'Lab', vehicleType = 'taxi';
  int step = 0;
  bool loading = false, hidePassword = true;

  void message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<XFile?> chooseImage(String title) async {
    return showModalBottomSheet<XFile?>(
      context: context,
      backgroundColor: card,
      builder: (sheet) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.all(14), child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Camera'), onTap: () async {
          final f = await picker.pickImage(source: ImageSource.camera, imageQuality: 82, maxWidth: 1400);
          if (sheet.mounted) Navigator.pop(sheet, f);
        }),
        ListTile(leading: const Icon(Icons.photo_library), title: const Text('Gallery'), onTap: () async {
          final f = await picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1400);
          if (sheet.mounted) Navigator.pop(sheet, f);
        }),
      ])),
    );
  }

  Future<void> pick(String key) async {
    try {
      final f = await chooseImage('Dooro sawirka $key');
      if (f == null || !mounted) return;
      setState(() {
        if (key == 'darawalka') profilePhoto = f;
        if (key == 'buugga gaariga') bookPhoto = f;
        if (key == 'licence-ka') licencePhoto = f;
        if (key == 'kaadhka aqoonsiga') identityPhoto = f;
      });
    } catch (e) { message('Sawirka lama dooran karin: $e'); }
  }

  Widget field(String label, TextEditingController c, {TextInputType type = TextInputType.text, bool secret = false}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      controller: c, keyboardType: type, obscureText: secret && hidePassword,
      validator: (v) => v == null || v.trim().isEmpty ? 'Fadlan geli $label' : null,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(),
        suffixIcon: secret ? IconButton(
          onPressed: () => setState(() => hidePassword = !hidePassword),
          icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)) : null),
    ));

  Widget imageUpload(String title, XFile? file, String key) => Card(
    color: card,
    child: ListTile(
      onTap: loading ? null : () => pick(key),
      leading: SizedBox(width: 62, height: 62, child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: file == null
          ? const ColoredBox(color: dark, child: Icon(Icons.add_a_photo))
          : Image.file(File(file.path), fit: BoxFit.cover))),
      title: Text(title),
      subtitle: Text(file == null ? 'Camera / Gallery — sawir geli' : 'Sawir waa la doortay',
        style: TextStyle(color: file == null ? Colors.orangeAccent : green)),
      trailing: const Icon(Icons.chevron_right),
    ),
  );

  bool validateStep() {
    if (!_formKey.currentState!.validate()) return false;
    if (step == 0) {
      if (profilePhoto == null) { message('Sawirka darawalka waa qasab.'); return false; }
      final digits = normalizeDriverPhone(phone.text).replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length < 11 || digits.length > 13) { message('Geli lambar telefoon oo sax ah.'); return false; }
    }
    if (step == 1 && (vehicle.text.trim().isEmpty || color.text.trim().isEmpty || plate.text.trim().isEmpty)) {
      message('Buuxi nooca, midabka iyo taarikada gaariga.'); return false;
    }
    if (step == 2 && (bookId.text.trim().isEmpty || licenceId.text.trim().isEmpty ||
      identityId.text.trim().isEmpty || bookPhoto == null || licencePhoto == null || identityPhoto == null)) {
      message('Saddexda dukumenti mid kasta wuxuu u baahan yahay ID number iyo sawir.'); return false;
    }
    return true;
  }

  Future<String> uploadDocumentImage(FirebaseAuth signupAuth, String uid, String name, XFile image) {
    return uploadR2DriverDocument(image, name, firebaseAuth: signupAuth, ownerUid: uid);
  }

  Future<void> submit() async {
    if (!validateStep()) return;
    setState(() => loading = true);
    FirebaseApp? app;
    FirebaseAuth? signupAuth;
    try {
      final normalized = normalizeDriverPhone(phone.text);
      final email = driverAuthEmail(normalized);
      app = await Firebase.initializeApp(
        name: 'driverSignup_' + DateTime.now().microsecondsSinceEpoch.toString(),
        options: Firebase.app().options,
      ).timeout(const Duration(seconds: 20));
      signupAuth = FirebaseAuth.instanceFor(app: app);
      final credential = await signupAuth.createUserWithEmailAndPassword(email: email, password: password.text)
        .timeout(const Duration(seconds: 30));
      final user = credential.user;
      if (user == null) throw Exception('Akoonka lama abuuri karin.');
      final profileUrl = await uploadDocumentImage(signupAuth, user.uid, 'profile', profilePhoto!);
      final bookUrl = await uploadDocumentImage(signupAuth, user.uid, 'vehicle_book', bookPhoto!);
      final licenceUrl = await uploadDocumentImage(signupAuth, user.uid, 'licence', licencePhoto!);
      final identityUrl = await uploadDocumentImage(signupAuth, user.uid, 'identity_card', identityPhoto!);
      final city = defaultServiceAreas.firstWhere((c) => c['id'] == cityId);
      final fullName = [first.text.trim(), second.text.trim(), third.text.trim()].join(' ');
      final firestore = FirebaseFirestore.instanceFor(app: app);
      await firestore.collection('drivers').doc(user.uid).set({
        'uid': user.uid, 'name': fullName, 'firstName': first.text.trim(),
        'secondName': second.text.trim(), 'thirdName': third.text.trim(),
        'phone': normalized, 'authEmail': email, 'gender': gender,
        'profilePhotoUrl': profileUrl, 'vehicle': vehicle.text.trim(),
        'vehicleType': vehicleType, 'vehicleColor': color.text.trim(),
        'cityId': cityId, 'cityName': city['name'], 'plate': plate.text.trim(),
        'documents': {
          'vehicleBook': {'idNumber': bookId.text.trim(), 'imageUrl': bookUrl},
          'licence': {'idNumber': licenceId.text.trim(), 'imageUrl': licenceUrl},
          'identityCard': {'idNumber': identityId.text.trim(), 'imageUrl': identityUrl},
        },
        'status': 'pending', 'online': false,
        'createdAt': FieldValue.serverTimestamp(), 'registrationSource': 'driver_app',
      }).timeout(const Duration(seconds: 25));
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const DriverPendingSubmissionScreen()), (_) => false);
    } on FirebaseAuthException catch (e) {
      message(e.code == 'email-already-in-use'
        ? 'Lambarkan hore ayuu akoon ugu lahaa. Isku day Login.'
        : (e.message ?? 'Diiwaangelintu way fashilantay.'));
    } catch (e) { message('Diiwaangelintu way fashilantay: $e'); }
    finally {
      try { await signupAuth?.signOut().timeout(const Duration(seconds: 5)); } catch (_) {}
      try { await app?.delete().timeout(const Duration(seconds: 5)); } catch (_) {}
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    first.dispose(); second.dispose(); third.dispose(); phone.dispose(); password.dispose();
    vehicle.dispose(); color.dispose(); plate.dispose(); bookId.dispose(); licenceId.dispose(); identityId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('RYAN DRIVE — SIGN UP')),
    body: SafeArea(child: Form(
      key: _formKey,
      child: ListView(padding: const EdgeInsets.all(18), children: [
        Row(children: List.generate(3, (i) => Expanded(child: Container(
          height: 5, margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(color: i <= step ? green : Colors.white24, borderRadius: BorderRadius.circular(5)))))),
        const SizedBox(height: 22),
        if (step == 0) ...[
          const Text('PROFILE 1', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          imageUpload('Sawirka darawalka (waa qasab)', profilePhoto, 'darawalka'),
          field('Magaca koowaad', first), field('Magaca labaad', second), field('Magaca saddexaad', third),
          field('Password', password, secret: true),
          DropdownButtonFormField<String>(value: cityId,
            decoration: const InputDecoration(labelText: 'Dooro magaaladaada', border: OutlineInputBorder()),
            items: defaultServiceAreas.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['name'].toString()))).toList(),
            onChanged: loading ? null : (v) { if (v != null) setState(() => cityId = v); }),
          const SizedBox(height: 12),
          TextFormField(controller: phone, keyboardType: TextInputType.phone,
            validator: (v) => v == null || v.trim().isEmpty ? 'Geli lambarka telefoonka' : null,
            decoration: const InputDecoration(labelText: 'Geli number-ka', prefixText: '+252 ', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(value: gender,
            decoration: const InputDecoration(labelText: 'Jinsiga', border: OutlineInputBorder()),
            items: const [DropdownMenuItem(value: 'Lab', child: Text('Lab')), DropdownMenuItem(value: 'Dhedig', child: Text('Dhedig'))],
            onChanged: loading ? null : (v) { if (v != null) setState(() => gender = v); }),
        ] else if (step == 1) ...[
          const Text('XOGTA GAADHIGA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(value: vehicleType,
            decoration: const InputDecoration(labelText: 'Nooca gaariga', border: OutlineInputBorder()),
            items: const [DropdownMenuItem(value: 'taxi', child: Text('Taxi')), DropdownMenuItem(value: 'bajaj', child: Text('Bajaaj'))],
            onChanged: loading ? null : (v) { if (v != null) setState(() => vehicleType = v); }),
          const SizedBox(height: 12),
          field('Magaca / Model-ka gaariga', vehicle), field('Midabka gaariga', color), field('Taarikada gaariga', plate),
        ] else ...[
          const Text('DOCUMENTS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Dukumenti kasta geli ID number iyo sawir cad.'),
          const SizedBox(height: 14),
          const Text('1. BUUGGA GAADHIGA', style: TextStyle(fontWeight: FontWeight.bold)),
          field('ID number — Buugga gaariga', bookId), imageUpload('Sawirka buugga gaariga', bookPhoto, 'buugga gaariga'),
          const Divider(height: 28),
          const Text('2. LICENCE', style: TextStyle(fontWeight: FontWeight.bold)),
          field('ID number — Licence', licenceId), imageUpload('Upload licence document', licencePhoto, 'licence-ka'),
          const Divider(height: 28),
          const Text('3. KAADHKA AQOONSIGA', style: TextStyle(fontWeight: FontWeight.bold)),
          field('ID number — Kaadhka aqoonsiga', identityId), imageUpload('Sawirka kaadhka aqoonsiga', identityPhoto, 'kaadhka aqoonsiga'),
        ],
        const SizedBox(height: 20),
        Row(children: [
          if (step > 0) Expanded(child: OutlinedButton(
            onPressed: loading ? null : () => setState(() => step--), child: const Text('DIB U NOQO'))),
          if (step > 0) const SizedBox(width: 10),
          Expanded(child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.white),
            onPressed: loading ? null : () {
              if (!validateStep()) return;
              if (step < 2) setState(() => step++); else submit();
            },
            child: loading ? const CircularProgressIndicator()
              : Text(step < 2 ? 'XIGA →' : 'DONE — DIR CODSIGA'))),
        ]),
        if (step == 2) const Padding(padding: EdgeInsets.only(top: 12),
          child: Text('Codsigaaga waxaa hubinaya maamulka. Shaqada ma bilaabi kartid ilaa laguu ansixiyo.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.orangeAccent))),
      ]),
    )),
  );
}

class DriverPendingSubmissionScreen extends StatelessWidget {
  const DriverPendingSubmissionScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Padding(
    padding: const EdgeInsets.all(26),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.hourglass_top_rounded, color: Colors.orange, size: 76),
      const SizedBox(height: 18),
      const Text('CODSIGA WAA LA DIRAY', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      const Text('Maamulka RYAN TAXI ayaa hubinaya xogtaada iyo dukumentiyadaada. Marka laguu ansixiyo ayaad Login samayn kartaa.', textAlign: TextAlign.center),
      const SizedBox(height: 22),
      ElevatedButton(onPressed: () => Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const DriverLoginScreen()), (_) => false),
        child: const Text('KU NOQO LOGIN')),
    ]),
  )));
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
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('drivers').doc(driverId).snapshots(),
      builder: (context, snapshot) {
        final status = snapshot.data?.data()?['status']?.toString() ?? 'pending';

        if (status == 'approved') {
          return DriverHomeScreen(driverId: driverId);
        }

        final rejected = status == 'rejected';
        final suspended = status == 'suspended';
        return Scaffold(
          appBar: AppBar(title: const Text('RYAN TAXI - DARAWAL')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    rejected || suspended ? Icons.block_rounded : Icons.hourglass_top,
                    color: rejected || suspended ? Colors.redAccent : Colors.orange,
                    size: 80,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    rejected
                        ? 'CODSIGA WAA LA DIIDAY'
                        : suspended
                            ? 'AKOONKA WAA LA HAKIYEY'
                            : 'CODSIGA WAA LA SUGAYAA',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    rejected
                        ? 'La xiriir maamulka RYAN TAXI.'
                        : suspended
                            ? 'La xiriir maamulka si akoonka dib loogu furo.'
                            : 'Admin-ka ayaa weli hubinaya xogtaada.',
                    textAlign: TextAlign.center,
                  ),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: CircularProgressIndicator(),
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

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  bool online = false;
  bool loading = false;
  bool sendingSos = false;
  StreamSubscription<String>? _pushTokenSubscription;
  StreamSubscription<DatabaseEvent>? _driverMapSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _activeTripMapSubscription;
  final MapController _driverHomeMapController = MapController();
  LatLng? _driverMapPosition;
  LatLng? _activeTripPickup;

  Future<void> _saveDriverPushToken(String token) async {
    if (token.isEmpty) return;
    await db.collection('driverPushTokens').doc(widget.driverId).set({
      'token': token,
      'platform': 'android',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _registerPushNotifications() async {
    try {
      final permission = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('RYAN TAXI trip notifications permission denied.');
        return;
      }
      final androidNotifications = tripNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidNotifications?.requestNotificationsPermission();
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _saveDriverPushToken(token);
      _pushTokenSubscription ??=
          FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        unawaited(_saveDriverPushToken(newToken));
      });
    } catch (e) {
      debugPrint('RYAN TAXI push token registration failed: $e');
    }
  }
  DatabaseReference get locationRef =>
      rtdb.ref('onlineDrivers/${widget.driverId}');

  @override
  void initState() {
    super.initState();
    _registerPushNotifications();
    _listenToActiveTripMap();
    _driverMapSubscription = locationRef.onValue.listen((event) {
      final raw = event.snapshot.value;
      if (raw is Map) {
        final data = Map<dynamic, dynamic>.from(raw);
        final lat = data['latitude'];
        final lng = data['longitude'];
        if (lat is num && lng is num && mounted) {
          setState(() => _driverMapPosition = LatLng(lat.toDouble(), lng.toDouble()));
          if (_activeTripPickup != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _fitDriverMapToTrip();
            });
          }
        }
      }
    });
    _restoreOnlineState();
  }

  void _listenToActiveTripMap() {
    _activeTripMapSubscription = db.collection('trips')
        .where('driverId', isEqualTo: widget.driverId)
        .snapshots()
        .listen((snapshot) {
      final activeDocs = snapshot.docs.where((doc) =>
          ['accepted', 'arrived', 'ongoing'].contains(doc.data()['status']))
          .toList();
      if (activeDocs.isEmpty) {
        if (mounted) setState(() => _activeTripPickup = null);
        return;
      }
      final trip = activeDocs.first.data();
      final lat = trip['pickupLatitude'];
      final lng = trip['pickupLongitude'];
      if (lat is! num || lng is! num || !mounted) return;
      setState(() {
        _activeTripPickup = LatLng(lat.toDouble(), lng.toDouble());
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitDriverMapToTrip();
      });
    }, onError: (error) {
      debugPrint('RYAN DRIVE active trip map listener: $error');
    });
  }

  void _fitDriverMapToTrip() {
    final driver = _driverMapPosition;
    final pickup = _activeTripPickup;
    try {
      if (pickup != null && driver != null) {
        _driverHomeMapController.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([pickup, driver]),
          padding: const EdgeInsets.fromLTRB(90, 120, 90, 430),
          maxZoom: 16,
        ));
      } else if (pickup != null) {
        _driverHomeMapController.move(pickup, 16);
      } else if (driver != null) {
        _driverHomeMapController.move(driver, 15);
      }
    } catch (error) {
      debugPrint('RYAN DRIVE map camera: $error');
    }
  }

  Future<void> _restoreOnlineState() async {
    try {
      final profile = await db.collection('drivers').doc(widget.driverId).get()
          .timeout(const Duration(seconds: 10));
      final data = profile.data();
      if (!profile.exists || data == null ||
          data['status'] != 'approved' || data['online'] != true) {
        return;
      }

      final vehicleType = data['vehicleType']?.toString();
      final cityId = data['cityId']?.toString() ?? '';
      if ((vehicleType != 'taxi' && vehicleType != 'bajaj') || cityId.isEmpty) return;
      final areaDoc = await db.collection('serviceAreas').doc(cityId).get();
      if (!areaDoc.exists || areaDoc.data()?['enabled'] != true) return;

      final presence = await locationRef.get()
          .timeout(const Duration(seconds: 8));
      final raw = presence.value;
      if (raw is! Map) {
        await db.collection('drivers').doc(widget.driverId).update({
          'online': false,
        }).timeout(const Duration(seconds: 5));
        return;
      }

      final presenceData = Map<dynamic, dynamic>.from(raw);
      final updatedAt = presenceData['updatedAt'];
      final isFresh = updatedAt is num &&
          DateTime.now().millisecondsSinceEpoch - updatedAt.toInt() <= 120000;
      final correctVehicle = presenceData['vehicleType']?.toString() == vehicleType;
      final correctCity = presenceData['cityId']?.toString() == cityId;
      if (!isFresh || !correctVehicle || !correctCity) {
        await locationRef.remove().timeout(const Duration(seconds: 5));
        await db.collection('drivers').doc(widget.driverId).update({
          'online': false,
        }).timeout(const Duration(seconds: 5));
        return;
      }

      if (!await checkLocationPermission()) {
        await goOffline();
        return;
      }
      try {
        await _startDriverLocationService(vehicleType!, cityId);
      } catch (_) {
        await goOffline();
        rethrow;
      }
      if (!mounted) return;
      setState(() => online = true);
      showMessage('Xaaladdaadii ONLINE waa la soo celiyey.');
    } catch (e) {
      // Do not silently overwrite server state when the network is unavailable.
      showMessage('Xaaladda ONLINE lama soo celin karin. Hubi internet-ka: $e');
    }
  }

  Future<void> _startDriverLocationService(
    String vehicleType,
    String cityId,
  ) async {
    if (await FlutterForegroundTask.isRunningService) return;

    final notificationPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      final requested =
          await FlutterForegroundTask.requestNotificationPermission();
      if (requested != NotificationPermission.granted) {
        throw Exception(
          'Oggolow ogeysiisyada RYAN TAXI si adeegga ONLINE-ku u sii shaqeeyo.',
        );
      }
    }

    await FlutterForegroundTask.saveData(
      key: 'ryan_driver_uid',
      value: widget.driverId,
    );
    await FlutterForegroundTask.saveData(
      key: 'ryan_driver_vehicle',
      value: vehicleType,
    );
    await FlutterForegroundTask.saveData(
      key: 'ryan_driver_city',
      value: cityId,
    );

    final result = await FlutterForegroundTask.startService(
      serviceId: 5401,
      serviceTypes: [ForegroundServiceTypes.location],
      notificationTitle: 'RYAN TAXI - DARAWAL ONLINE',
      notificationText: 'GPS-kaaga waa lala socdaa si rakaabku kuu helo.',
      callback: startRyanTaxiDriverLocationTask,
    );
    if (result is ServiceRequestFailure) {
      throw Exception('Foreground GPS service ma bilaaban: ${result.error}');
    }
    if (!await FlutterForegroundTask.isRunningService) {
      throw Exception('Android ma xaqiijin adeegga GPS-ka background.');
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

  Future<void> sendDriverSos() async {
    if (sendingSos) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: card,
        title: const Text('GARGAAR DEGDEG AH'),
        content: const Text(
          'Ma hubtaa inaad SOS u dirayso maamulka RYAN TAXI? '
          'Goobtaada GPS-ka iyo lambarkaaga ayaa lala wadaagayaa maamulka.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('JOOJI'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DIR SOS'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => sendingSos = true);
    try {
      if (!await checkLocationPermission()) {
        throw Exception('Daar GPS-ka si goobtaada loogu diro maamulka.');
      }
      final profile = await db.collection('drivers').doc(widget.driverId).get()
          .timeout(const Duration(seconds: 10));
      if (!profile.exists || profile.data() == null) {
        throw Exception('Xogta darawalka lama helin.');
      }
      final driver = profile.data()!;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      ).timeout(const Duration(seconds: 14));

      await db.collection('safetyAlerts').add({
        'passengerUid': widget.driverId,
        'senderRole': 'driver',
        'senderName': driver['name']?.toString() ?? 'Darawal RYAN TAXI',
        'passengerPhone': driver['phone']?.toString() ?? '',
        'driverId': widget.driverId,
        'driverName': driver['name']?.toString() ?? 'Darawal RYAN TAXI',
        'latitude': position.latitude,
        'longitude': position.longitude,
        'status': 'open',
        'type': 'sos',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 10));

      showMessage('SOS waa la diray. Maamulka RYAN TAXI wuxuu helay goobtaada.');
    } catch (e) {
      showMessage('SOS lama diri karin: $e');
    } finally {
      if (mounted) setState(() => sendingSos = false);
    }
  }

  Future<void> goOnline() async {
    if (loading || online) return;

    // Show the driver's requested state immediately; Firebase confirmation
    // continues in the background and rolls the UI back if it fails.
    setState(() {
      online = true;
      loading = true;
    });
    String stage = 'hubinta akoonka';

    try {
      final driverProfile = await db
          .collection('drivers')
          .doc(widget.driverId)
          .get()
          .timeout(const Duration(seconds: 6));

      final driverData = driverProfile.data();
      if (!driverProfile.exists ||
          driverData?['status']?.toString() != 'approved') {
        throw Exception('Akoonka darawalka lama ansixin ama waa la hakiyey. La xiriir maamulka.');
      }

      final driverVehicleType = driverData?['vehicleType']?.toString();
      if (driverVehicleType != 'taxi' && driverVehicleType != 'bajaj') {
        throw Exception('Nooca gaariga akoonkaaga laguma darin. Maamulka ha kuu doorto TAXI ama BAJAAJ.');
      }
      final driverCityId = driverData?['cityId']?.toString() ?? '';
      if (driverCityId.isEmpty) {
        throw Exception('Magaalada laguu xilsaaray maqan tahay. La xiriir maamulka.');
      }

      stage = 'hubinta magaalada iyo GPS-ka';
      if (!await checkLocationPermission()) {
        throw Exception('App-ka u oggolow Location, GPS-kana daar.');
      }

      // Check the city and obtain a recent cached GPS fix in parallel.
      final results = await Future.wait<dynamic>([
        db.collection('serviceAreas').doc(driverCityId).get()
            .timeout(const Duration(seconds: 6)),
        Geolocator.getLastKnownPosition(),
      ]).timeout(const Duration(seconds: 7));

      final serviceArea = results[0] as DocumentSnapshot<Map<String, dynamic>>;
      if (!serviceArea.exists || serviceArea.data()?['enabled'] != true) {
        throw Exception('Magaaladaada hadda adeegga RYAN TAXI kama furna.');
      }

      Position? position = results[1] as Position?;
      final cachedIsFresh = position != null &&
          DateTime.now().difference(position.timestamp).inSeconds.abs() <= 120;

      if (!cachedIsFresh) {
        stage = 'helitaanka GPS cusub';
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        ).timeout(const Duration(seconds: 9));
      }

      if (position == null) {
        throw Exception('GPS-ka goob sax ah ma helin. Dib u daar Location.');
      }

      stage = 'dirista xogta ONLINE';
      // Register disconnect cleanup without making the driver wait for its
      // acknowledgement. The actual presence writes below remain required.
      locationRef.onDisconnect().remove().then((_) {}, onError: (_) {});

      // RTDB is the live-presence source used by passenger maps.
      // Do not make driver availability depend on a slower Firestore profile write.
      await locationRef.set({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'vehicleType': driverVehicleType,
        'cityId': driverCityId,
        'updatedAt': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 10));

      // Keep the Firestore profile mirror in sync, but never block ONLINE
      // confirmation or delete a valid RTDB presence if this secondary write is slow.
      unawaited(
        db.collection('drivers').doc(widget.driverId).update({
          'online': true,
        }).timeout(const Duration(seconds: 15)).catchError((error) {
          debugPrint('Driver online profile mirror failed: $error');
        }),
      );

      await _startDriverLocationService(driverVehicleType!, driverCityId);
      if (!mounted) return;
      showMessage('Waxaad hadda tahay ONLINE. GPS-ku wuu sii shaqaynayaa marka shaashaddu xirmato.');
    } catch (e) {
      // If Firebase or Android rejects the service, do not leave a false ONLINE state.
      try {
        await FlutterForegroundTask.stopService()
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
      if (mounted) setState(() => online = false);
      try {
        await Future.wait([
          locationRef.remove().timeout(const Duration(seconds: 2)),
          db.collection('drivers').doc(widget.driverId).update({
            'online': false,
          }).timeout(const Duration(seconds: 2)),
        ]).timeout(const Duration(seconds: 3));
      } catch (_) {}
      showMessage('ONLINE lama xaqiijin ($stage): $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> goOffline() async {
    // OFFLINE is reflected on screen immediately; Firebase cleanup runs after.
    if (mounted) {
      setState(() {
        online = false;
        loading = false;
      });
    }

    try {
      final stopResult = await FlutterForegroundTask.stopService()
          .timeout(const Duration(seconds: 4));
      if (stopResult is ServiceRequestFailure) {
        debugPrint('RYAN TAXI foreground service stop failed: ${stopResult.error}');
      }
    } catch (e) {
      debugPrint('RYAN TAXI foreground service stop error: $e');
    }

    try {
      await Future.wait([
        locationRef.remove().timeout(const Duration(seconds: 4)),
        db.collection('drivers').doc(widget.driverId).update({
          'online': false,
        }).timeout(const Duration(seconds: 4)),
      ]).timeout(const Duration(seconds: 5));
    } catch (e) {
      showMessage('Shaashaddu OFFLINE ayay noqotay, balse Firebase wali lama xaqiijin: $e');
    }
  }

  Future<void> logout() async {
    // Cleanup is bounded; it must never prevent the account from signing out.
    await goOffline().timeout(const Duration(seconds: 5), onTimeout: () {});
    await auth.signOut().timeout(const Duration(seconds: 5));
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      (_) => false,
    );
  }
  @override
  void dispose() {
    _pushTokenSubscription?.cancel();
    _driverMapSubscription?.cancel();
    _activeTripMapSubscription?.cancel();
    // Do not stop the foreground service here: Android must keep tracking
    // while the Activity is hidden/locked. The OFFLINE action stops it.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF101C2B),
        title: const Text('RYAN TAXI • DARAWAL'),
        actions: [
          IconButton(
            tooltip: 'Change language',
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const LanguageSelectionScreen(),
            )),
            icon: const Icon(Icons.language),
          ),
          PopupMenuButton<String>(
            tooltip: 'Exit iyo Logout',
            onSelected: (value) async {
              if (value == 'customer') {
                goOffline();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const CustomerDashboard()),
                  (_) => false,
                );
              } else if (value == 'logout') {
                await logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'customer', child: Text('U gudub shaashadda rakaabka')),
              PopupMenuItem(value: 'logout', child: Text('Ka bax account-ka')),
            ],
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _driverHomeMapController,
              options: MapOptions(
                initialCenter: _driverMapPosition ?? hargeisaCenter,
                initialZoom: 14,
                minZoom: 10,
                maxZoom: 19,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}?access_token=$mapboxAccessToken',
                  userAgentPackageName: 'com.ryantaxi.ryan_taxi',
                ),
                if (_driverMapPosition != null || _activeTripPickup != null)
                  MarkerLayer(markers: [
                    if (_activeTripPickup != null)
                      Marker(
                        point: _activeTripPickup!,
                        width: 46,
                        height: 46,
                        child: const Icon(Icons.person_pin_circle,
                          color: Colors.blueAccent, size: 42),
                      ),
                    if (_driverMapPosition != null)
                      Marker(
                        point: _driverMapPosition!,
                        width: 58,
                        height: 58,
                        child: Container(
                          decoration: BoxDecoration(
                            color: green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
                          ),
                          child: const Icon(Icons.local_taxi_rounded, color: Colors.white, size: 30),
                        ),
                      ),
                  ]),
              ],
            ),
          ),
          Positioned(
            top: 12,
            left: 14,
            right: 14,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xEE101C2B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('XAALADDA DARAWALKA', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                        const SizedBox(height: 3),
                        Row(children: [
                          Icon(Icons.circle, size: 9, color: online ? green : Colors.orange),
                          const SizedBox(width: 7),
                          Text(online ? 'ONLINE • WAA LAGU HELI KARAA' : 'OFFLINE • MA JIRTO DALAB', style: TextStyle(color: online ? green : Colors.orange, fontWeight: FontWeight.w900, fontSize: 13)),
                        ]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: const Color(0xEE101C2B),
                  borderRadius: BorderRadius.circular(14),
                  child: IconButton(
                    tooltip: 'Khariidadda dib u eeg',
                    onPressed: _fitDriverMapToTrip,
                    icon: const Icon(Icons.my_location, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.57,
            minChildSize: 0.34,
            maxChildSize: 0.92,
            snap: true,
            snapSizes: const [0.57, 0.92],
            builder: (context, scrollController) => Container(
              decoration: const BoxDecoration(
                color: Color(0xFF191919),
                borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 16)],
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  Center(child: Container(
                    width: 42, height: 5,
                    decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(8)),
                  )),
                  const SizedBox(height: 16),
                  Row(children: [
                    const Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DIYAAR MA U TAHAY SAFAR?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        SizedBox(height: 4),
                        Text('Daar ONLINE si rakaabku kuu arko.', style: TextStyle(color: Colors.white60, fontSize: 12)),
                      ],
                    )),
                    Switch(
                      value: online,
                      onChanged: loading ? null : (value) {
                        if (value) { goOnline(); } else { goOffline(); }
                      },
                      activeColor: green,
                    ),
                  ]),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF263238),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: online ? green.withOpacity(0.6) : Colors.white12),
                    ),
                    child: Row(children: [
                      Icon(online ? Icons.wifi_rounded : Icons.wifi_off_rounded, color: online ? green : Colors.orange, size: 30),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(loading ? 'GOOBTA WAA LA HUBINAYAA...' : (online ? 'ONLINE • GPS-KU WAA SHAQAYNAYAA' : 'OFFLINE'),
                            style: TextStyle(color: online ? green : Colors.orange, fontWeight: FontWeight.w900, fontSize: 12)),
                          const SizedBox(height: 3),
                          Text(online ? 'Rakaabku waxay arki karaan goobtaada.' : 'Waxaad heli doontaa dalab markaad ONLINE noqoto.',
                            style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      )),
                      if (loading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: sendingSos ? null : sendDriverSos,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade800,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      icon: sendingSos
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.sos, size: 23),
                      label: Text(sendingSos ? 'SOS WAA LA DIRAYAA...' : 'SOS • GARGAAR DEGDEG AH', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DriverDailySummary(driverId: widget.driverId),
                  const SizedBox(height: 12),
                  TripHistoryPanel(uid: widget.driverId, forDriver: true),
                  const SizedBox(height: 10),
                  DriverCommissionPanel(driverId: widget.driverId),
                  const SizedBox(height: 14),
                  const Text('DALABYADA SAFARRADA', style: TextStyle(color: green, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  DriverTripInbox(driverId: widget.driverId),
                  const SizedBox(height: 12),
                  const NoticeFeed(),
                ],
              ),
            ),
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
  String? trackingMode;
  Position? lastPosition;
  bool updatingDistance = false;
  bool actionLoading = false;
  static const int requestResponseSeconds = 15;
  final Map<String, Timer> _requestTimers = {};
  final Map<String, Timer> _scheduledActivationTimers = {};
  final Map<String, Timer> _acceptedApproachTimers = {};
  final Map<String, DateTime> _requestDeadlines = {};
  final Map<String, double> _requestProgress = {};
  final Set<String> _autoForwarding = {};
  final Set<String> _expiredRequests = {};

  void _syncRequestCountdowns(
    List<DocumentSnapshot<Map<String, dynamic>>> requests,
  ) {
    final activeIds = requests.map((doc) => doc.id).toSet();
    for (final id in _requestTimers.keys.toList()) {
      if (!activeIds.contains(id)) {
        _requestTimers.remove(id)?.cancel();
        _requestDeadlines.remove(id);
        _requestProgress.remove(id);
        _autoForwarding.remove(id);
        _expiredRequests.remove(id);
      }
    }
    for (final id in _scheduledActivationTimers.keys.toList()) {
      if (!activeIds.contains(id)) _scheduledActivationTimers.remove(id)?.cancel();
    }

    for (final doc in requests) {
      if (!doc.exists) continue;
      final data = doc.data() ?? <String, dynamic>{};
      final scheduleValue = data['pickupScheduledAt'];
      final scheduledAt = scheduleValue is Timestamp ? scheduleValue.toDate() : null;
      final now = DateTime.now();

      if (scheduledAt != null && scheduledAt.isAfter(now)) {
        if (!_scheduledActivationTimers.containsKey(doc.id)) {
          _scheduledActivationTimers[doc.id] = Timer(scheduledAt.difference(now), () async {
            _scheduledActivationTimers.remove(doc.id);
            if (!mounted) return;
            try {
              final latest = await db.collection('trips').doc(doc.id).get();
              final latestData = latest.data();
              if (latest.exists && latestData != null &&
                  latestData['status'] == 'requested' &&
                  latestData['driverId'] == widget.driverId) {
                _syncRequestCountdowns([latest]);
                if (mounted) setState(() {});
              }
            } catch (e) {
              debugPrint('RYAN TAXI scheduled request activation failed: $e');
            }
          });
        }
        continue;
      }
      _scheduledActivationTimers.remove(doc.id)?.cancel();
      if (_requestTimers.containsKey(doc.id) ||
          _autoForwarding.contains(doc.id) ||
          _expiredRequests.contains(doc.id)) continue;

      final assignedValue = data['forwardedAt'] is Timestamp
          ? data['forwardedAt'] as Timestamp
          : data['requestedAt'] is Timestamp
              ? data['requestedAt'] as Timestamp
              : null;
      var assignedAt = assignedValue?.toDate() ?? now;
      if (scheduledAt != null && scheduledAt.isAfter(assignedAt)) {
        assignedAt = scheduledAt;
      }
      final deadline = assignedAt.add(const Duration(seconds: requestResponseSeconds));
      _requestDeadlines[doc.id] = deadline;

      void tick(Timer timer) {
        if (!mounted) { timer.cancel(); return; }
        final remaining = deadline.difference(DateTime.now()).inMilliseconds;
        final progress = (1 - remaining /
          const Duration(seconds: requestResponseSeconds).inMilliseconds)
          .clamp(0.0, 1.0).toDouble();
        setState(() => _requestProgress[doc.id] = progress);
        if (remaining <= 0) {
          timer.cancel();
          _requestTimers.remove(doc.id);
          if (_autoForwarding.add(doc.id)) {
            _expiredRequests.add(doc.id);
            unawaited(_autoForwardExpiredRequest(doc.id));
          }
        }
      }
      _requestTimers[doc.id] = Timer.periodic(const Duration(milliseconds: 150), tick);
      tick(_requestTimers[doc.id]!);
    }
  }

  void _syncAcceptedApproachTimers(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> trips,
  ) {
    final activeIds = trips.map((doc) => doc.id).toSet();
    for (final id in _acceptedApproachTimers.keys.toList()) {
      if (!activeIds.contains(id)) _acceptedApproachTimers.remove(id)?.cancel();
    }
    for (final doc in trips) {
      final value = doc.data()['pickupScheduledAt'];
      if (value is! Timestamp) {
        _acceptedApproachTimers.remove(doc.id)?.cancel();
        continue;
      }
      final scheduledAt = value.toDate();
      if (!scheduledAt.isAfter(DateTime.now())) {
        _acceptedApproachTimers.remove(doc.id)?.cancel();
        continue;
      }
      if (!_acceptedApproachTimers.containsKey(doc.id)) {
        _acceptedApproachTimers[doc.id] = Timer(scheduledAt.difference(DateTime.now()), () {
          _acceptedApproachTimers.remove(doc.id);
          if (mounted) setState(() {});
        });
      }
    }
  }

  Future<void> _autoForwardExpiredRequest(String tripId) async {
    if (!mounted) return;
    showMessage('Waqtigii jawaabta wuu dhammaaday. Dalabka waxaa loo gudbinayaa darawal kale.');
    await forwardTrip(tripId);
    if (mounted) setState(() => _autoForwarding.remove(tripId));
  }

  double _progressForRequest(String tripId) =>
      (_requestProgress[tripId] ?? 0).clamp(0.0, 1.0).toDouble();

  int _secondsLeftForRequest(String tripId) {
    final deadline = _requestDeadlines[tripId];
    if (deadline == null) return requestResponseSeconds;
    return deadline.difference(DateTime.now()).inSeconds.clamp(0, requestResponseSeconds).toInt();
  }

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

  Future<void> cancelDriverRequest(String tripId) async {
    if (actionLoading) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel dalabka?'),
        content: const Text('Ma hubtaa inaad joojinayso dalabkan rakaabka?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('MAYA'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('HAA, CANCEL'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => actionLoading = true);
    try {
      await db.runTransaction((transaction) async {
        final ref = db.collection('trips').doc(tripId);
        final snapshot = await transaction.get(ref);
        final data = snapshot.data();
        if (!snapshot.exists || data == null ||
            data['driverId'] != widget.driverId ||
            data['status'] != 'requested') {
          throw Exception('Dalabkan hadda lama cancel-gareyn karo.');
        }
        transaction.update(ref, {
          'status': 'cancelled',
          'cancelledBy': 'driver',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
      });
      showMessage('Dalabka waad cancel-gareysay.');
    } catch (e) {
      showMessage('Dalabka lama cancel-gareyn: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> respond(String tripId, String status) async {
    if (actionLoading || status != 'accepted') return;
    setState(() => actionLoading = true);
    try {
      final profile = await db.collection('drivers').doc(widget.driverId).get();
      final driverData = profile.data() ?? <String, dynamic>{};
      await db.runTransaction((transaction) async {
        final ref = db.collection('trips').doc(tripId);
        final snapshot = await transaction.get(ref);
        final trip = snapshot.data();
        if (!snapshot.exists || trip == null ||
            trip['driverId'] != widget.driverId ||
            trip['status'] != 'requested') {
          throw Exception('Waqtigii dalabkan wuu dhammaaday ama darawal kale ayaa loo gudbiyey.');
        }
        transaction.update(ref, {
          'status': 'accepted',
          'driverName': driverData['name']?.toString() ?? 'Darawal',
          'driverPhone': driverData['phone']?.toString() ?? '',
          'driverVehicle': driverData['vehicle']?.toString() ?? '',
          'driverPlate': driverData['plate']?.toString() ?? '',
          'driverPhotoUrl': driverData['profilePhotoUrl']?.toString() ?? '',
          'respondedAt': FieldValue.serverTimestamp(),
        });
      });
      showMessage('Safarka waad aqbashay.');
    } catch (e) {
      showMessage('Jawaabta lama kaydin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> forwardTrip(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final tripRef = db.collection('trips').doc(tripId);
      final tripSnapshot = await tripRef.get();
      final trip = tripSnapshot.data();
      if (!tripSnapshot.exists || trip == null ||
          trip['status'] != 'requested' ||
          trip['driverId'] != widget.driverId) {
        throw Exception('Dalabkan hadda adiga kuma xirna.');
      }

      final vehicleType = trip['vehicleType']?.toString() ?? '';
      final pickupLat = (trip['pickupLatitude'] as num?)?.toDouble();
      final pickupLng = (trip['pickupLongitude'] as num?)?.toDouble();
      if ((vehicleType != 'taxi' && vehicleType != 'bajaj') ||
          pickupLat == null || pickupLng == null) {
        throw Exception('Xogta dalabka oo dhammaystiran lama helin.');
      }

      final forwardedIds = List<String>.from(
        trip['forwardedDriverIds'] ?? const <String>[],
      );
      final excludedIds = <String>{...forwardedIds, widget.driverId};

      final onlineSnapshot = await rtdb.ref('onlineDrivers').get();
      final rawOnline = onlineSnapshot.value;
      if (rawOnline is! Map) {
        throw Exception('Darawal kale oo ONLINE ah hadda lama helin.');
      }

      String? nextDriverId;
      double shortestDistance = double.infinity;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final entry in rawOnline.entries) {
        final candidateId = entry.key.toString();
        if (excludedIds.contains(candidateId) || entry.value is! Map) continue;
        final candidate = Map<dynamic, dynamic>.from(entry.value as Map);
        if (candidate['vehicleType']?.toString() != vehicleType) continue;
        if (candidate['cityId']?.toString() != trip['cityId']?.toString()) continue;
        final lat = candidate['latitude'];
        final lng = candidate['longitude'];
        final updatedAt = candidate['updatedAt'];
        if (lat is! num || lng is! num || updatedAt is! num) continue;
        if (nowMs - updatedAt.toInt() > 120000) continue;

        final distance = Geolocator.distanceBetween(
          pickupLat, pickupLng, lat.toDouble(), lng.toDouble(),
        );
        if (distance < shortestDistance) {
          shortestDistance = distance;
          nextDriverId = candidateId;
        }
      }

      if (nextDriverId == null) {
        throw Exception('Darawal kale oo ${vehicleType == 'taxi' ? 'TAXI' : 'BAJAAJ'} ah oo ONLINE ah hadda lama helin. Dalabku weli adiga ayuu kuu yaallaa.');
      }

      await db.runTransaction((transaction) async {
        final latest = await transaction.get(tripRef);
        final latestTrip = latest.data();
        if (!latest.exists || latestTrip == null ||
            latestTrip['status'] != 'requested' ||
            latestTrip['driverId'] != widget.driverId) {
          throw Exception('Dalabkan mar hore ayaa la aqbalay ama loo gudbiyey.');
        }
        final latestForwarded = List<String>.from(
          latestTrip['forwardedDriverIds'] ?? const <String>[],
        );
        if (latestForwarded.contains(nextDriverId)) {
          throw Exception('Darawalka xiga mar hore ayaa loo diray dalabkan.');
        }
        transaction.update(tripRef, {
          'driverId': nextDriverId,
          'driverName': '',
          'driverPhone': '',
          'driverVehicle': '',
          'driverPlate': '',
          'forwardedDriverIds': FieldValue.arrayUnion([widget.driverId]),
          'forwardedAt': FieldValue.serverTimestamp(),
        });
      });

      // Notify the newly assigned driver after the atomic reassignment.
      // Notification failure must never roll back or hide the live trip request.
      try {
        final user = auth.currentUser;
        final idToken = await user?.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          final response = await http.post(
            Uri.parse('https://ryan-taxi-push.cabdihakiimjaamac112.workers.dev'),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'tripId': tripId}),
          ).timeout(const Duration(seconds: 12));
          if (response.statusCode != 200) {
            debugPrint('RYAN TAXI forwarded push failed: ${response.statusCode} ${response.body}');
          }
        }
      } catch (pushError) {
        debugPrint('RYAN TAXI forwarded push error: $pushError');
      }
      showMessage('Dalabka waxaa loo gudbiyey darawal kale.');
    } catch (e) {
      showMessage('Dalabka lama gudbin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> markArrived(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final position = await currentPosition();
      if (position.accuracy > 50) {
        throw Exception('GPS-ku sax ma aha. Sug GPS sax ah ka hor xaqiijinta imaanshaha.');
      }
      final ref = db.collection('trips').doc(tripId);
      await db.runTransaction((transaction) async {
        final snap = await transaction.get(ref);
        final data = snap.data();
        if (!snap.exists || data == null ||
            data['driverId'] != widget.driverId || data['status'] != 'accepted') {
          throw Exception('Safarkan hadda lama xaqiijin karo.');
        }
        final scheduledValue = data['pickupScheduledAt'];
        if (scheduledValue is Timestamp && scheduledValue.toDate().isAfter(DateTime.now())) {
          throw Exception('Waqtiga ballanta wali ma gaarin. Sug waqtiga qaadista.');
        }
        transaction.update(ref, {
          'status': 'arrived',
          'arrivedAt': FieldValue.serverTimestamp(),
          'arrivedLatitude': position.latitude,
          'arrivedLongitude': position.longitude,
          'lastLatitude': position.latitude,
          'lastLongitude': position.longitude,
          'distanceUpdatedAt': FieldValue.serverTimestamp(),
        });
      });
      showMessage('Waxaad xaqiijisay inaad goobta rakaabka timid. Rakaabkana waa la ogeysiiyey.');
    } catch (e) {
      showMessage('Imaanshaha lama xaqiijin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> startTrip(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final position = await currentPosition();
      final ref = db.collection('trips').doc(tripId);
      await db.runTransaction((transaction) async {
        final snap = await transaction.get(ref);
        final data = snap.data();
        if (!snap.exists || data == null ||
            data['driverId'] != widget.driverId || data['status'] != 'arrived') {
          throw Exception('Marka hore xaqiiji inaad goobta rakaabka timid.');
        }
        final scheduledValue = data['pickupScheduledAt'];
        if (scheduledValue is Timestamp && scheduledValue.toDate().isAfter(DateTime.now())) {
          throw Exception('Safarka lama bilaabi karo ka hor waqtiga ballanta.');
        }
        transaction.update(ref, {
          'status': 'ongoing',
          'startedAt': FieldValue.serverTimestamp(),
          'startLatitude': position.latitude,
          'startLongitude': position.longitude,
          'lastLatitude': position.latitude,
          'lastLongitude': position.longitude,
          'distanceMeters': 0.0,
          'distanceUpdatedAt': FieldValue.serverTimestamp(),
        });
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

  void beginApproachTracking(String tripId) {
    if (trackingTripId == tripId &&
        trackingMode == 'approach' &&
        tripPositionSubscription != null) return;
    tripPositionSubscription?.cancel();
    trackingTripId = tripId;
    trackingMode = 'approach';
    tripPositionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((position) async {
      if (trackingTripId != tripId || position.accuracy > 50) return;
      try {
        final ref = db.collection('trips').doc(tripId);
        final snap = await ref.get();
        final data = snap.data();
        if (!snap.exists || data == null ||
            data['driverId'] != widget.driverId ||
            !['accepted', 'arrived'].contains(data['status'])) return;
        await ref.update({
          'lastLatitude': position.latitude,
          'lastLongitude': position.longitude,
          'distanceUpdatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // A later GPS point retries the live location update.
      }
    }, onError: (error) {
      showMessage('GPS-ka marka rakaabka loo socdo: $error');
    });
  }

  void beginTripTracking(String tripId) {
    if (trackingTripId == tripId &&
        trackingMode == 'trip' &&
        tripPositionSubscription != null) return;
    tripPositionSubscription?.cancel();
    trackingTripId = tripId;
    trackingMode = 'trip';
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
          // During paid waiting, keep the latest GPS point but freeze
          // billable distance so the passenger is not charged for waiting.
          if (data['waitingStatus'] == 'active') {
            transaction.update(ref, {
              'distanceMeters': oldDistance,
              'lastLatitude': position.latitude,
              'lastLongitude': position.longitude,
              'distanceUpdatedAt': FieldValue.serverTimestamp(),
            });
            return;
          }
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

  Future<void> startWaiting(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      await db.collection('trips').doc(tripId).update({
        'waitingStatus': 'active',
        'waitStartedAt': FieldValue.serverTimestamp(),
        'waitingFareSLSH': 0,
      });
      showMessage('Sugitaanku wuu bilaabmay. Safarka ha dhamaystirin ilaa aad joojiso sugitaanka.');
    } catch (e) {
      showMessage('Sugitaanka lama bilaabi karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> rejectWaiting(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      await db.collection('trips').doc(tripId).update({
        'waitingStatus': 'rejected',
        'waitingRespondedAt': FieldValue.serverTimestamp(),
      });
      showMessage('Codsiga sugitaanka waa la diiday.');
    } catch (e) {
      showMessage('Codsiga lama diidi karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> stopWaiting(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final ref = db.collection('trips').doc(tripId);
      final snap = await ref.get();
      final data = snap.data();
      final started = data?['waitStartedAt'];
      if (!snap.exists || data == null || data['status'] != 'ongoing' ||
          data['driverId'] != widget.driverId ||
          data['waitingStatus'] != 'active' || started is! Timestamp) {
        throw Exception('Xogta sugitaanka lama xaqiijin karo.');
      }
      final elapsed = DateTime.now().difference(started.toDate()).inSeconds;
      final seconds = elapsed < 0 ? 0 : elapsed;
      final perMinute = (data['waitingRatePerMinute'] as num?)?.toDouble();
      if (perMinute == null || perMinute < 0) {
        throw Exception('Qiimaha sugitaanka magaalada kuma jiro dalabkan.');
      }
      final minutes = (seconds / 60).ceil();
      final amount = minutes * perMinute;
      await ref.update({
        'waitingStatus': 'stopped',
        'waitEndedAt': FieldValue.serverTimestamp(),
        'waitingSeconds': seconds,
        'waitingMinutes': minutes,
        'waitingRatePerMinute': perMinute,
        'waitingFareSLSH': double.parse(amount.toStringAsFixed(2)),
      });
      showMessage('Sugitaanku wuu dhammaaday. Lacagta sugitaanka: ${money(amount)}');
    } catch (e) {
      showMessage('Sugitaanka lama joojin karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> endTrip(String tripId) async {
    if (actionLoading) return;
    setState(() => actionLoading = true);
    try {
      final position = await currentPosition();
      final settings = await db.collection('settings').doc('app').get();
      final settingsData = settings.data() ?? <String, dynamic>{};
      final pointsRate = (settingsData['pointsPerKm'] as num?)?.toDouble() ?? 1.76;
      if (!pointsRate.isFinite || pointsRate < 0) {
        throw Exception('Qiimaha dhibcaha KM-kiiba ma saxna.');
      }

      final ref = db.collection('trips').doc(tripId);
      var completedFare = 0.0;
      var completedPoints = 0.0;
      var completedDistance = 0.0;

      // Finalization is atomic: duplicate taps cannot complete or charge twice.
      await db.runTransaction((transaction) async {
        final snap = await transaction.get(ref);
        final data = snap.data();
        if (!snap.exists || data == null ||
            data['driverId'] != widget.driverId ||
            data['status'] != 'ongoing') {
          throw Exception('Safarkan hadda lama dhammeystiri karo.');
        }

        final waitingStatus = data['waitingStatus']?.toString() ?? 'none';
        if (waitingStatus == 'active' || waitingStatus == 'requested') {
          throw Exception('Sugitaanku wali ma dhammaan. Marka hore jooji sugitaanka ama go’aami codsiga.');
        }
        if (!['none', 'stopped', 'rejected'].contains(waitingStatus)) {
          throw Exception('Xaaladda sugitaanka lama xaqiijin karo.');
        }

        final rate = (data['farePerKm'] as num?)?.toDouble();
        if (rate == null || !rate.isFinite || rate <= 0) {
          throw Exception('Qiimaha KM-ka magaalada kuma jiro dalabkan.');
        }

        var distanceMeters = (data['distanceMeters'] as num?)?.toDouble() ?? 0;
        if (!distanceMeters.isFinite || distanceMeters < 0) {
          throw Exception('Masaafada safarka lama xaqiijin karo.');
        }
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

        final storedWaitingFare =
            (data['waitingFareSLSH'] as num?)?.toDouble() ?? 0;
        if (!storedWaitingFare.isFinite || storedWaitingFare < 0) {
          throw Exception('Lacagta sugitaanka lama xaqiijin karo.');
        }

        final distanceKm = distanceMeters / 1000;
        final distanceFare =
            double.parse((distanceKm * rate).toStringAsFixed(2));
        final waitingFare =
            double.parse(storedWaitingFare.toStringAsFixed(2));
        final fare = double.parse(
          (distanceFare + waitingFare).toStringAsFixed(2),
        );
        final points =
            double.parse((distanceKm * pointsRate).toStringAsFixed(2));

        transaction.update(ref, {
          'status': 'completed',
          'endedAt': FieldValue.serverTimestamp(),
          'distanceMeters': distanceMeters,
          'finalLatitude': position.latitude,
          'finalLongitude': position.longitude,
          'farePerKm': rate,
          'distanceFareSLSH': distanceFare,
          'waitingFareSLSH': waitingFare,
          'fareSLSH': fare,
          'pointsEarned': points,
        });

        completedFare = fare;
        completedPoints = points;
        completedDistance = distanceMeters;
      });

      tripPositionSubscription?.cancel();
      tripPositionSubscription = null;
      trackingTripId = null;
      lastPosition = null;
      showMessage('Safarku wuu dhammaaday. Masaafad: ${(completedDistance / 1000).toStringAsFixed(2)} KM. Lacagta: ${money(completedFare)}. Dhibco: ${completedPoints.toStringAsFixed(2)}');
    } catch (e) {
      showMessage('Safarka lama dhammeystiri karin: $e');
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }
  @override
  void dispose() {
    tripPositionSubscription?.cancel();
    for (final timer in _requestTimers.values) {
      timer.cancel();
    }
    for (final timer in _scheduledActivationTimers.values) {
      timer.cancel();
    }
    for (final timer in _acceptedApproachTimers.values) {
      timer.cancel();
    }
    _requestTimers.clear();
    _scheduledActivationTimers.clear();
    _acceptedApproachTimers.clear();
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
          ['accepted', 'arrived'].contains(d.data()['status'])).toList();
        _syncAcceptedApproachTimers(acceptedTrips);
        if (activeTrip != null) {
          beginTripTracking(activeTrip.id);
        } else if (acceptedTrips.isNotEmpty) {
          beginApproachTracking(acceptedTrips.first.id);
        } else if (trackingTripId != null) {
          tripPositionSubscription?.cancel();
          tripPositionSubscription = null;
          trackingTripId = null;
          trackingMode = null;
          lastPosition = null;
        }

        final requests = docs.where((doc) =>
          doc.data()['status'] == 'requested').toList();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncRequestCountdowns(requests);
        });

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
                      Builder(builder: (context) {
                        final value = doc.data()['pickupScheduledAt'];
                        final when = value is Timestamp ? value.toDate().toLocal() : null;
                        final futureBooking = when != null && when.isAfter(DateTime.now());
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              futureBooking ? 'BALLAN LA AQBALAY' :
                                doc.data()['status'] == 'arrived' ? 'DARAWALKU WUU YIMID' : 'SAFAR LA AQBALAY',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: green),
                            ),
                            if (when != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'WAQTIGA QAADISTA: ${MaterialLocalizations.of(context).formatMediumDate(when)} • ${TimeOfDay.fromDateTime(when).format(context)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.orangeAccent),
                                ),
                              ),
                            if (futureBooking)
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text('Ballanta waa la xaqiijiyey. Xaqiijinta imaanshaha waxay furmaysaa marka waqtiga qaadistu gaaro.', style: TextStyle(color: Colors.white70)),
                              ),
                          ],
                        );
                      }),
                      Text('Magaca rakaabka: ${doc.data()['passengerName'] ?? 'Rakaab'}'),
                      Text('Telefoonka rakaabka: ${doc.data()['passengerPhone'] ?? '—'}'),
                      if ((doc.data()['passengerPhone'] ?? '').toString().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => callPhone(doc.data()['passengerPhone'].toString()),
                          icon: const Icon(Icons.call),
                          label: const Text('WAC RAKAABKA'),
                        ),
                      if (doc.data()['pickupLatitude'] is num &&
                          doc.data()['pickupLongitude'] is num) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 190,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Builder(builder: (context) {
                              final tripData = doc.data();
                              final pickup = LatLng(
                                (tripData['pickupLatitude'] as num).toDouble(),
                                (tripData['pickupLongitude'] as num).toDouble(),
                              );
                              final driverLat = (tripData['lastLatitude'] as num?)?.toDouble();
                              final driverLng = (tripData['lastLongitude'] as num?)?.toDouble();
                              final hasDriver = driverLat != null && driverLng != null;
                              return FlutterMap(
                                options: MapOptions(
                                  initialCenter: hasDriver ? LatLng(driverLat!, driverLng!) : pickup,
                                  initialZoom: 14,
                                  minZoom: 10,
                                  maxZoom: 18,
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}?access_token=$mapboxAccessToken',
                                    userAgentPackageName: 'com.ryantaxi.ryan_taxi',
                                  ),
                                  MarkerLayer(markers: [
                                    Marker(
                                      point: pickup,
                                      width: 42,
                                      height: 42,
                                      child: const Icon(Icons.person_pin_circle,
                                        color: Colors.blue, size: 38),
                                    ),
                                    if (hasDriver)
                                      Marker(
                                        point: LatLng(driverLat!, driverLng!),
                                        width: 42,
                                        height: 42,
                                        child: const TaxiMapMarker(),
                                      ),
                                  ]),
                                  RichAttributionWidget(
                                    attributions: [
                                      TextSourceAttribution('© OpenStreetMap contributors'),
                                    ],
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                        const Text('Khariidadda rakaabka iyo goobtaada GPS way is cusboonaysiinayaan inta aad u socoto.'),
                      ],
                      const SizedBox(height: 8),
                      if (doc.data()['status'] == 'accepted' &&
                          !(doc.data()['pickupScheduledAt'] is Timestamp &&
                            (doc.data()['pickupScheduledAt'] as Timestamp).toDate().isAfter(DateTime.now())))
                        ElevatedButton.icon(
                          onPressed: actionLoading ? null : () => markArrived(doc.id),
                          style: ElevatedButton.styleFrom(backgroundColor: green),
                          icon: const Icon(Icons.location_on),
                          label: actionLoading
                              ? const CircularProgressIndicator()
                              : const Text('WAXAAN JOOGAA GOOBTA RAKAABKA'),
                        ),
                      if (doc.data()['status'] == 'arrived') ...[
                        const Text('Rakaabka u sheeg inaad timid, kadibna safarka bilow.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70)),
                        ElevatedButton(
                          onPressed: actionLoading ? null : () => startTrip(doc.id),
                          style: ElevatedButton.styleFrom(backgroundColor: green),
                          child: actionLoading
                              ? const CircularProgressIndicator()
                              : const Text('BILAAB SAFAR'),
                        ),
                      ],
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
                      Text('Magaca rakaabka: ${activeTrip.data()['passengerName'] ?? 'Rakaab'}'),
                      Text('Telefoonka rakaabka: ${activeTrip.data()['passengerPhone'] ?? '—'}'),
                      if ((activeTrip.data()['passengerPhone'] ?? '').toString().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => callPhone(activeTrip.data()['passengerPhone'].toString()),
                          icon: const Icon(Icons.call),
                          label: const Text('WAC RAKAABKA'),
                        ),
                      Text('Masaafada la cabbiray: ${(((activeTrip.data()['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2)} KM'),
                      Text('Sugitaan: ${activeTrip.data()['waitingStatus'] == 'active' ? 'WAA SOCDAA' : activeTrip.data()['waitingStatus'] == 'requested' ? 'CODSI CUSUB' : 'MA JIRO'}'),
                      if (activeTrip.data()['waitingStatus'] == 'requested')
                        Row(children: [
                          Expanded(child: ElevatedButton(
                            onPressed: actionLoading ? null : () => startWaiting(activeTrip.id),
                            style: ElevatedButton.styleFrom(backgroundColor: green),
                            child: const Text('AQBAL SUGITAAN'))),
                          const SizedBox(width: 8),
                          Expanded(child: OutlinedButton(
                            onPressed: actionLoading ? null : () => rejectWaiting(activeTrip.id),
                            child: const Text('DIID'))),
                        ]),
                      if (activeTrip.data()['waitingStatus'] == 'active')
                        ElevatedButton(
                          onPressed: actionLoading ? null : () => stopWaiting(activeTrip.id),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                          child: const Text('JOOJI SUGITAAN'),
                        ),
                      if (activeTrip.data()['waitingStatus'] == 'active')
                        Text('Lacagta sugitaanka: ${money((activeTrip.data()['waitingFareSLSH'] as num?) ?? 0)}'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: actionLoading || activeTrip.data()['waitingStatus'] == 'active' || activeTrip.data()['waitingStatus'] == 'requested'
                            ? null : () => endTrip(activeTrip.id),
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
                      Builder(builder: (context) {
                        final value = data['pickupScheduledAt'];
                        final when = value is Timestamp ? value.toDate().toLocal() : null;
                        final futureBooking = when != null && when.isAfter(DateTime.now());
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(futureBooking ? 'DALAB JADWALAYSAN' : 'DALAB CUSUB',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: green)),
                            if (when != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'WAQTIGA QAADISTA: ${MaterialLocalizations.of(context).formatMediumDate(when)} • ${TimeOfDay.fromDateTime(when).format(context)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.orangeAccent),
                                ),
                              ),
                          ],
                        );
                      }),
                      Text('Magaca rakaabka: ${data['passengerName'] ?? 'Rakaab'}'),
                      Text('Telefoonka rakaabka: ${data['passengerPhone'] ?? '—'}'),
                      if ((data['passengerPhone'] ?? '').toString().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => callPhone(data['passengerPhone'].toString()),
                          icon: const Icon(Icons.call),
                          label: const Text('WAC RAKAABKA'),
                        ),
                      const SizedBox(height: 10),
                      if (data['pickupScheduledAt'] is Timestamp &&
                          (data['pickupScheduledAt'] as Timestamp).toDate().isAfter(DateTime.now()))
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.7)),
                          ),
                          child: const Text(
                            'Ballantan lama dhaafinayo 15 ilbiriqsi. Waxaad hadda AQBALI kartaa si aad u xaqiijiso ballanta; haddii aan la aqbalin, jawaab-celintu waxay bilaabmaysaa waqtiga qaadista.',
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('WAQTIGA JAWAABTA',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                                  Text('${_secondsLeftForRequest(doc.id)}s',
                                    style: const TextStyle(color: green, fontWeight: FontWeight.w900)),
                                ],
                              ),
                              const SizedBox(height: 7),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: LinearProgressIndicator(
                                  value: _progressForRequest(doc.id),
                                  minHeight: 12,
                                  backgroundColor: Colors.white24,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _progressForRequest(doc.id) >= 0.75 ? Colors.orange : green),
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text('Haddii aad AQBAL weydo inta xariiqdu buuxsamayso, dalabku si toos ah ayuu ugu gudbayaa darawal kale.',
                                style: TextStyle(fontSize: 11, color: Colors.white70)),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: actionLoading || _autoForwarding.contains(doc.id) ? null : () => respond(doc.id, 'accepted'),
                              style: ElevatedButton.styleFrom(backgroundColor: green),
                              child: const Text('AQBAL'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: actionLoading || _autoForwarding.contains(doc.id) ? null : () => forwardTrip(doc.id),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70, width: 1.5),
                              ),
                              child: const Text('GUDbi'),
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


Widget _comingSoonCommissionCard(
  BuildContext context, {
  required String title,
  required String subtitle,
}) {
  return Card(
    color: card,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Adeeggan waa Coming Soon.')),
          );
      },
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            const Icon(Icons.hourglass_top_rounded, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(
                    color: green, fontWeight: FontWeight.bold, fontSize: 15,
                  )),
                  const SizedBox(height: 5),
                  Text(subtitle, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 7),
                  const Text('COMING SOON',
                    style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Icon(Icons.lock_clock_rounded, color: Colors.white54),
          ],
        ),
      ),
    ),
  );
}

class DriverCommissionPanel extends StatelessWidget {
  final String driverId;
  const DriverCommissionPanel({super.key, required this.driverId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('driverCommissions')
          .where('driverId', isEqualTo: driverId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(color: card, child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Komishanka lama akhrin karo: ${snapshot.error}'),
          ));
        }
        final records = [...(snapshot.data?.docs ?? [])];
        records.sort((a, b) {
          final av = a.data()['createdAt'];
          final bv = b.data()['createdAt'];
          final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
          final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
          return bt.compareTo(at);
        });
        final pending = records.where((d) => d.data()['status'] == 'pending')
            .fold<double>(0, (sum, d) =>
              sum + ((d.data()['commissionSLSH'] as num?)?.toDouble() ?? 0));
        final paid = records.where((d) => d.data()['status'] == 'paid')
            .fold<double>(0, (sum, d) =>
              sum + ((d.data()['commissionSLSH'] as num?)?.toDouble() ?? 0));
        return Card(color: card, child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('KOMISHANKAYGA', style: TextStyle(
              color: green, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _commissionMetric('WELI LAGU LEEYAHAY', pending)),
              const SizedBox(width: 10),
              Expanded(child: _commissionMetric('LA BIXIYEY', paid)),
            ]),
            const SizedBox(height: 16),
            const Text('DIIWAANKA SAFARRADA', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (snapshot.connectionState == ConnectionState.waiting && records.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (records.isEmpty)
              const EmptyText('Weli komishan safar laguma diiwaangelin.')
            else
              ...records.map((doc) {
                final d = doc.data();
                final amount = (d['commissionSLSH'] as num?) ?? 0;
                final fare = (d['fareSLSH'] as num?) ?? 0;
                final status = d['status']?.toString() ?? 'pending';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x263FAE61),
                    child: Icon(Icons.receipt_long, color: green)),
                  title: Text('Safar: ${doc.id}', maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                  subtitle: Text('Qiimaha: ${money(fare)} • ${d['commissionPercent'] ?? 0}%'),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(money(amount), style: const TextStyle(
                        color: green, fontWeight: FontWeight.bold)),
                      Text(status == 'paid' ? 'LA BIXIYEY' : 'WELI LAGU LEEYAHAY',
                        style: const TextStyle(fontSize: 9, color: Colors.white60)),
                    ]),
                );
              }),
          ]),
        ));
      },
    );
  }
}

Widget _commissionMetric(String label, double value) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: Colors.black.withOpacity(0.18),
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: Colors.white12)),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 9, color: Colors.white60)),
    const SizedBox(height: 6),
    Text(money(value), style: const TextStyle(
      color: green, fontWeight: FontWeight.w900, fontSize: 17)),
  ]),
);

class CommissionAdminPanel extends StatelessWidget {
  const CommissionAdminPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('driverCommissions').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Diiwaanka komishanka lama akhrin karo: ${snapshot.error}');
        }
        final records = [...(snapshot.data?.docs ?? [])];
        records.sort((a, b) {
          final av = a.data()['createdAt'];
          final bv = b.data()['createdAt'];
          final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
          final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
          return bt.compareTo(at);
        });
        final pending = records.where((d) => d.data()['status'] == 'pending')
            .fold<double>(0, (sum, d) =>
              sum + ((d.data()['commissionSLSH'] as num?)?.toDouble() ?? 0));
        final paid = records.where((d) => d.data()['status'] == 'paid')
            .fold<double>(0, (sum, d) =>
              sum + ((d.data()['commissionSLSH'] as num?)?.toDouble() ?? 0));
        final drivers = records.map((d) => d.data()['driverId']?.toString() ?? '')
            .where((id) => id.isNotEmpty).toSet().length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('KOOBKA KOMISHANKA', style: TextStyle(
            color: green, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(width: 210, child: _commissionMetric('WELI LAGU LEEYAHAY', pending)),
            SizedBox(width: 210, child: _commissionMetric('LA BIXIYEY', paid)),
            SizedBox(width: 150, child: Card(color: card, child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('DARAWALLO', style: TextStyle(fontSize: 9, color: Colors.white60)),
                const SizedBox(height: 6),
                Text('$drivers', style: const TextStyle(
                  color: green, fontSize: 17, fontWeight: FontWeight.w900)),
              ])))),
          ]),
          const SizedBox(height: 14),
          const Text('DIIWAANKA KOMISHANKA', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (snapshot.connectionState == ConnectionState.waiting && records.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (records.isEmpty)
            const EmptyText('Weli komishan safar laguma diiwaangelin.')
          else
            ...records.map((doc) {
              final d = doc.data();
              final status = d['status']?.toString() ?? 'pending';
              return Card(color: card, child: ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: green),
                title: Text('Darawal: ${d['driverId'] ?? '—'}',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('Safar: ${doc.id} • Qiime: ${money((d['fareSLSH'] as num?) ?? 0)}'
                  '\\nHeerka: ${d['commissionPercent'] ?? 0}% • ${status == 'paid' ? 'La bixiyey' : 'Weli lagu leeyahay'}'),
                trailing: Text(money((d['commissionSLSH'] as num?) ?? 0),
                  style: const TextStyle(color: green, fontWeight: FontWeight.bold)),
              ));
            }),
          const SizedBox(height: 8),
          const Text('Ogow: qaybtaan waa diiwaan iyo dabagal. Calaamadinta lacag-bixinta iyo dejinta heerka komishanka wali lama hawlgelin.',
            style: TextStyle(color: Colors.white60, fontSize: 11)),
        ]);
      },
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
  String selectedDriverVehicleType = 'taxi';
  String selectedDriverCityId = 'hargeisa';
  bool loading = false;
  XFile? selectedDriverPhoto;
  final ImagePicker imagePicker = ImagePicker();

  Future<void> pickDriverPhoto() async {
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1200,
      );
      if (image != null && mounted) setState(() => selectedDriverPhoto = image);
    } catch (e) {
      message('Sawirka lama dooran karin: $e');
    }
  }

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
        selectedDriverPhoto == null || digits.length < 11 || digits.length > 13) {
      message('Fadlan buuxi xogta darawalka oo dooro sawirkiisa.');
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

      final profilePhotoUrl = await uploadR2DriverDocument(
        selectedDriverPhoto!, 'profile', ownerUid: createdUser.uid,
      );

      await db.collection('drivers').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'profilePhotoUrl': profilePhotoUrl,
        'name': driverName,
        'phone': normalizedPhone,
        'authEmail': loginEmail,
        'vehicle': car,
        'vehicleType': selectedDriverVehicleType,
        'cityId': selectedDriverCityId,
        'cityName': defaultServiceAreas.firstWhere((c) => c['id'] == selectedDriverCityId)['name'],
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
      if (mounted) setState(() => selectedDriverPhoto = null);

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
            DropdownButtonFormField<String>(
              value: selectedDriverVehicleType,
              decoration: const InputDecoration(
                labelText: 'VEHICLE TYPE',
                prefixIcon: Icon(Icons.local_taxi),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'taxi', child: Text('TAXI')),
                DropdownMenuItem(value: 'bajaj', child: Text('BAJAAJ')),
              ],
              onChanged: loading ? null : (value) {
                if (value != null) setState(() => selectedDriverVehicleType = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedDriverCityId,
              decoration: const InputDecoration(
                labelText: 'MAGAALADA DARAWALKA',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: defaultServiceAreas.map((city) => DropdownMenuItem<String>(
                value: city['id'].toString(),
                child: Text(city['name'].toString()),
              )).toList(),
              onChanged: loading ? null : (value) {
                if (value != null) setState(() => selectedDriverCityId = value);
              },
            ),
            const SizedBox(height: 12),
            field('PLATE NUMBER', plate, Icons.confirmation_number),
            const SizedBox(height: 8),
            Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFF203B4B),
                  backgroundImage: selectedDriverPhoto == null
                      ? null
                      : FileImage(File(selectedDriverPhoto!.path)),
                  child: selectedDriverPhoto == null
                      ? const Icon(Icons.person, color: Colors.white70, size: 34)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: loading ? null : pickDriverPhoto,
                    icon: const Icon(Icons.add_a_photo),
                    label: Text(selectedDriverPhoto == null
                        ? 'DOORO SAWIRKA DARAWALKA'
                        : 'BEDDEL SAWIRKA DARAWALKA'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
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
                              'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}?access_token=$mapboxAccessToken',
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


class ServiceAreasAdminPanel extends StatefulWidget {
  const ServiceAreasAdminPanel({super.key});
  @override
  State<ServiceAreasAdminPanel> createState() => _ServiceAreasAdminPanelState();
}

class _ServiceAreasAdminPanelState extends State<ServiceAreasAdminPanel> {
  bool seeding = false;

  @override
  void initState() {
    super.initState();
    seedDefaults();
  }

  Future<void> seedDefaults() async {
    if (auth.currentUser?.uid != adminUid || seeding) return;
    seeding = true;
    try {
      for (final city in defaultServiceAreas) {
        final ref = db.collection('serviceAreas').doc(city['id'].toString());
        final existing = await ref.get();
        if (!existing.exists) {
          await ref.set({
            ...city,
            'enabled': true,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          final data = existing.data() ?? <String, dynamic>{};
          final defaults = <String, dynamic>{};
          if (data['farePerKm'] is! num) defaults['farePerKm'] = city['farePerKm'];
          if (data['waitingPerMinute'] is! num) defaults['waitingPerMinute'] = city['waitingPerMinute'];
          if (defaults.isNotEmpty) {
            await ref.set({...defaults, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Magaalooyinka lama diyaarin: $e')),
        );
      }
    } finally {
      seeding = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('serviceAreas').snapshots(),
          builder: (context, snapshot) {
            final docs = snapshot.data?.docs ?? [];
            if (snapshot.hasError) return Text('Magaalooyinka lama akhrin karo: \${snapshot.error}');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Fur ama xir adeegga magaalo kasta. Darawalka iyo rakaabku waa inay isku magaalo ku jiraan.',
                  style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 10),
                if (snapshot.connectionState == ConnectionState.waiting && docs.isEmpty)
                  const LinearProgressIndicator(),
                ...docs.map((doc) {
                  final data = doc.data();
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(data['name']?.toString() ?? doc.id),
                    subtitle: Text('Xadka adeegga: ${data['radiusKm'] ?? '—'} km'),
                    value: data['enabled'] == true,
                    activeColor: green,
                    onChanged: (value) async {
                      try {
                        await doc.reference.update({
                          'enabled': value,
                          'updatedAt': FieldValue.serverTimestamp(),
                        });
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Isbeddelka lama kaydin: $e')),
                          );
                        }
                      }
                    },
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}


// ADMIN DASHBOARD
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selected = 0;
  static const items = <_AdminNavItem>[
    _AdminNavItem('Dulmar guud', Icons.dashboard_rounded),
    _AdminNavItem('Darawallada', Icons.directions_car_rounded),
    _AdminNavItem('Rakaabka', Icons.people_alt_rounded),
    _AdminNavItem('Safarrada', Icons.route_rounded),
    _AdminNavItem('Khariidadda', Icons.map_rounded),
    _AdminNavItem('Gurmadka SOS', Icons.sos_rounded),
    _AdminNavItem('Magaalooyinka', Icons.location_city_rounded),
    _AdminNavItem('Qiimaha safarka', Icons.payments_rounded),
    _AdminNavItem('Komishanka', Icons.account_balance_wallet_rounded),
    _AdminNavItem('Ogeysiisyada', Icons.campaign_rounded),
  ];

  Future<void> logout(BuildContext context) async {
    await auth.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (_) => initialEntryScreen()), (_) => false);
  }

  void choose(int index, {bool close = false}) {
    setState(() => selected = index);
    if (close && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  Widget sidebar({required bool drawer}) {
    return Container(
      width: 245,
      color: const Color(0xFF101C2B),
      child: SafeArea(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 22, 18, 24),
            child: Row(children: [
              CircleAvatar(radius: 22, backgroundColor: Color(0x263FAE61),
                child: Icon(Icons.local_taxi, color: green, size: 25)),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RYAN TAXI', style: TextStyle(color: Colors.white,
                    fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  SizedBox(height: 3),
                  Text('ADMIN CONTROL PANEL', style: TextStyle(
                    color: Colors.white54, fontSize: 9, letterSpacing: 1)),
                ])),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: Align(alignment: Alignment.centerLeft,
              child: Text('MAAMULKA', style: TextStyle(color: Colors.white38,
                fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4))),
          ),
          Expanded(child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final active = selected == index;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => choose(index, close: drawer),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                    decoration: BoxDecoration(
                      color: active ? green.withOpacity(0.16) : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: active ? green.withOpacity(0.35) : Colors.transparent),
                    ),
                    child: Row(children: [
                      Icon(items[index].icon, size: 19, color: active ? green : Colors.white60),
                      const SizedBox(width: 12),
                      Expanded(child: Text(items[index].title, style: TextStyle(
                        color: active ? Colors.white : Colors.white70,
                        fontSize: 13, fontWeight: active ? FontWeight.w800 : FontWeight.w500))),
                      if (active) const Icon(Icons.chevron_right, color: green, size: 18),
                    ]),
                  ),
                ),
              );
            },
          )),
          const Divider(color: Colors.white12, height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Color(0xFFFF8585)),
            title: const Text('Ka bax maamulka', style: TextStyle(color: Color(0xFFFF9999), fontSize: 13)),
            onTap: () => logout(context),
          ),
        ]),
      ),
    );
  }

  Widget pageHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: const BoxDecoration(color: Color(0xFF101C2B),
        border: Border(bottom: BorderSide(color: Colors.white10))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(items[selected].title.toUpperCase(), style: const TextStyle(
            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 4),
          const Text('RYAN TAXI  /  MAAMULKA', style: TextStyle(
            color: Colors.white54, fontSize: 10, letterSpacing: 1)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: green.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20), border: Border.all(color: green.withOpacity(0.3))),
          child: const Row(children: [
            Icon(Icons.circle, color: green, size: 7), SizedBox(width: 7),
            Text('LIVE SYSTEM', style: TextStyle(color: green, fontSize: 10, fontWeight: FontWeight.w800)),
          ]),
        ),
      ]),
    );
  }

  Widget panel(String title, Widget child) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF142235),
      borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
      const SizedBox(height: 13), child,
    ]),
  );

  Widget overview(List<QueryDocumentSnapshot<Map<String, dynamic>>> drivers,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> trips,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> passengers,
      int pending, int online, double width) {
    final cols = width >= 650 ? 4 : 2;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(17),
          gradient: const LinearGradient(colors: [Color(0xFF183B36), Color(0xFF101C2B)]),
          border: Border.all(color: green.withOpacity(0.3))),
        child: const Row(children: [
          Icon(Icons.admin_panel_settings, color: green, size: 38), SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('CONTROL CENTER', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.4)),
            SizedBox(height: 5),
            Text('KU SOO DHAWOOW MAAMULE', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('Maamul guud ee adeegga RYAN TAXI', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
          Icon(Icons.verified_user, color: green, size: 23),
        ]),
      ),
      const SizedBox(height: 20),
      const Text('TUSMADA NIDAAMKA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: cols, crossAxisSpacing: 12, mainAxisSpacing: 12,
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: width >= 650 ? 1.9 : 1.55,
        children: [
          StatCard(title: 'Darawallada', value: drivers.length.toString(), icon: Icons.directions_car),
          StatCard(title: 'Sugaya ansixinta', value: pending.toString(), icon: Icons.pending_actions),
          StatCard(title: 'Rakaabka', value: passengers.length.toString(), icon: Icons.people_alt),
          StatCard(title: 'Dhammaan safarrada', value: trips.length.toString(), icon: Icons.route),
          StatCard(title: 'Safarro socda', value: trips.where((t) =>
            ['requested', 'accepted', 'arrived', 'ongoing'].contains(t.data()['status'])).length.toString(),
            icon: Icons.local_taxi),
          StatCard(title: 'Safarro dhammaaday', value: trips.where((t) =>
            t.data()['status'] == 'completed').length.toString(), icon: Icons.task_alt),
        ],
      ),
      const SizedBox(height: 14),
      panel('Xaaladda darawallada', Row(children: [
        const Icon(Icons.wifi_tethering, color: green), const SizedBox(width: 10),
        const Expanded(child: Text('Darawallo hadda ONLINE ah', style: TextStyle(color: Colors.white70))),
        Text(online.toString(), style: const TextStyle(color: green, fontSize: 22, fontWeight: FontWeight.w900)),
      ])),
      const SizedBox(height: 16),
      panel('HAWLAHA MAAMULKA', Wrap(spacing: 8, runSpacing: 8,
        children: List.generate(items.length - 1, (i) => ActionChip(
          avatar: Icon(items[i + 1].icon, size: 17, color: green),
          label: Text(items[i + 1].title),
          backgroundColor: const Color(0xFF203247),
          labelStyle: const TextStyle(color: Colors.white),
          side: const BorderSide(color: Colors.white12),
          onPressed: () => choose(i + 1),
        )),
      )),
    ]);
  }

  Widget section(List<QueryDocumentSnapshot<Map<String, dynamic>>> drivers,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> trips,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> passengers) {
    switch (selected) {
      case 1:
        return Column(children: [
          panel('DIIWAANGELI DARAWAL', const AddDriverForm()),
          const SizedBox(height: 16),
          panel('MAAMUL DARAWALLADA', drivers.isEmpty
            ? const EmptyText('Weli darawal isma diiwaangelin.')
            : Column(children: drivers.map((d) => DriverAdminCard(id: d.id, data: d.data())).toList())),
        ]);
      case 2:
        return panel('MAAMUL RAKAABKA', passengers.isEmpty
          ? const EmptyText('Weli rakaab isma diiwaangelin.')
          : Column(children: passengers.map((doc) {
              final data = doc.data();
              return Card(color: const Color(0xFF1A2B3E), child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF203B4B), child: Icon(Icons.person, color: green)),
                title: Text(data['phone']?.toString() ?? '—', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text('UID: ' + doc.id, style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ));
            }).toList()));
      case 3:
        return panel('DIIWAANKA SAFARRADA', trips.isEmpty
          ? const EmptyText('Weli safar lama diiwaangelin.')
          : Column(children: trips.map((doc) {
              final d = doc.data();
              final km = (((d['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000).toStringAsFixed(2);
              return Card(color: const Color(0xFF1A2B3E), child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFF203B4B), child: Icon(Icons.route, color: green)),
                title: Text(d['driverName']?.toString() ?? 'Darawal', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text('Rakaab: ' + (d['passengerPhone']?.toString() ?? '—') +
                  '\nXaalad: ' + (d['status']?.toString() ?? 'unknown') +
                  '\nMasaafad: ' + km + ' KM\nDhibco: ' + (d['pointsEarned']?.toString() ?? '0'),
                  style: const TextStyle(color: Colors.white60, height: 1.5)),
                trailing: Text(d['fareSLSH'] == null ? '—' : money(d['fareSLSH'] as num),
                  style: const TextStyle(color: green, fontWeight: FontWeight.w800)),
              ));
            }).toList()));
      case 4: return panel('KHARIIDADDA DARAWALLADA', const AdminLiveMap());
      case 5: return panel('GARGAARKA DEGDEGGA AH (SOS)', const SafetyAlertsPanel());
      case 6: return panel('MAGAALOOYINKA ADEEGGA', const ServiceAreasAdminPanel());
      case 7: return panel('QIIMAHA SAFARKA', const FareSettings());
      case 8: return panel('KOMISHANKA DARAWALLADA', const CommissionAdminPanel());
      case 9: return panel('OGEYSIIS', const NoticeCreator());
      default: return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 900;
      return Scaffold(
        backgroundColor: const Color(0xFF0B1220),
        appBar: desktop ? null : AppBar(
          backgroundColor: const Color(0xFF101C2B), foregroundColor: Colors.white,
          title: const Text('RYAN TAXI  ADMIN', style: TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              tooltip: 'Change language',
              onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => const LanguageSelectionScreen(),
              )),
              icon: const Icon(Icons.language),
            ),
            IconButton(onPressed: () => logout(context), icon: const Icon(Icons.logout)),
          ],
        ),
        drawer: desktop ? null : Drawer(backgroundColor: const Color(0xFF101C2B), child: sidebar(drawer: true)),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('drivers').snapshots(),
          builder: (context, ds) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('trips').snapshots(),
            builder: (context, ts) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db.collection('passengers').snapshots(),
              builder: (context, ps) {
                final drivers = ds.data?.docs ?? [];
                final trips = ts.data?.docs ?? [];
                final passengers = ps.data?.docs ?? [];
                final pending = drivers.where((d) => d.data()['status'] == 'pending').length;
                final online = drivers.where((d) => d.data()['online'] == true && d.data()['status'] == 'approved').length;
                final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (desktop) pageHeader(),
                  if (!desktop) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(items[selected].title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
                  Expanded(child: LayoutBuilder(builder: (context, box) => Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: desktop ? 1500 : 900),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(desktop ? 22 : 15),
                        child: selected == 0
                          ? overview(drivers, trips, passengers, pending, online, box.maxWidth)
                          : section(drivers, trips, passengers),
                      ),
                    ),
                  ))),
                ]);
                return desktop ? Row(children: [sidebar(drawer: false), Expanded(child: main)]) : main;
              },
            ),
          ),
        ),
      );
    });
  }
}

class _AdminNavItem {
  final String title;
  final IconData icon;
  const _AdminNavItem(this.title, this.icon);
}

class SafetyAlertsPanel extends StatelessWidget {
  const SafetyAlertsPanel({super.key});

  Future<void> resolveAlert(
    BuildContext context,
    String alertId,
  ) async {
    try {
      await db.collection('safetyAlerts').doc(alertId).update({
        'status': 'resolved',
        'resolvedAt': FieldValue.serverTimestamp(),
        'resolvedBy': auth.currentUser?.uid,
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Digniinta SOS waa la xalliyey.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Xaaladda SOS lama beddelin: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('safetyAlerts').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('SOS lama akhrin karo: ${snapshot.error}');
        }
        final alerts = [...(snapshot.data?.docs ?? [])];
        alerts.sort((a, b) {
          final at = a.data()['createdAt'];
          final bt = b.data()['createdAt'];
          final am = at is Timestamp ? at.millisecondsSinceEpoch : 0;
          final bm = bt is Timestamp ? bt.millisecondsSinceEpoch : 0;
          return bm.compareTo(am);
        });
        if (alerts.isEmpty) {
          return const EmptyText('Weli digniin SOS ah lama helin.');
        }
        return Column(
          children: alerts.map((doc) {
            final data = doc.data();
            final status = data['status']?.toString() ?? 'open';
            final phone = data['passengerPhone']?.toString() ?? '';
            final lat = data['latitude'];
            final lng = data['longitude'];
            return Card(
              color: const Color(0xFF321B20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: status == 'open' ? Colors.red : Colors.white12,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sos, color: Colors.red, size: 25),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SOS • ${phone.isEmpty ? 'Telefoon lama hayo' : phone}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          status == 'open' ? 'FURAN' : 'LA XALLIYEY',
                          style: TextStyle(
                            color: status == 'open' ? Colors.red : green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Diraha: ${data['senderRole'] == 'driver' ? 'DARAWAL' : 'RAKAAB'}'),
                    Text('Magaca: ${data['senderName'] ?? data['driverName'] ?? '—'}'),
                    if (data['driverName'] != null && data['senderRole'] != 'driver')
                      Text('Darawalka safarka: ${data['driverName']}'),
                    Text('Trip ID: ${data['tripId'] ?? '—'}'),
                    if (lat is num && lng is num)
                      Text('GPS: ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (phone.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => callPhone(phone),
                            icon: const Icon(Icons.call),
                            label: Text(data['senderRole'] == 'driver' ? 'WAC DARAWALKA' : 'WAC RAKAABKA'),
                          ),
                        if (lat is num && lng is num)
                          OutlinedButton.icon(
                            onPressed: () async {
                              final uri = Uri.parse('https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=17/${lat}/${lng}');
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('FUR GOOBTA GPS'),
                          ),
                        if (status == 'open')
                          ElevatedButton.icon(
                            onPressed: () => resolveAlert(context, doc.id),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                            ),
                            icon: const Icon(Icons.check),
                            label: const Text('XALLI DIGNIINTA'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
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

  Widget documentPreview(String title, Map<String, dynamic>? document) {
    final url = document?['imageUrl']?.toString() ?? '';
    final idNumber = document?['idNumber']?.toString() ?? '—';
    return Card(
      color: const Color(0xFF1A2B3E),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Lambarka aqoonsiga: $idNumber', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          if (url.isEmpty)
            const Text('Sawirka lama hayo.', style: TextStyle(color: Colors.orangeAccent))
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AuthenticatedDriverImage(
                url: url, height: 190, width: double.infinity, fit: BoxFit.contain,
              ),
            ),
        ]),
      ),
    );
  }

  void showDriverDocuments(BuildContext context) {
    final docs = data['documents'] is Map
        ? Map<String, dynamic>.from(data['documents'] as Map)
        : <String, dynamic>{};
    final book = docs['vehicleBook'] is Map
        ? Map<String, dynamic>.from(docs['vehicleBook'] as Map) : null;
    final licence = docs['licence'] is Map
        ? Map<String, dynamic>.from(docs['licence'] as Map) : null;
    final identity = docs['identityCard'] is Map
        ? Map<String, dynamic>.from(docs['identityCard'] as Map) : null;
    final profileUrl = data['profilePhotoUrl']?.toString() ?? '';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF101C2B),
        title: Text('DOKUMENTIYADA • ${data['name'] ?? 'DARAWAL'}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('SAWIRKA DARAWALKA', style: TextStyle(fontWeight: FontWeight.w900, color: green)),
              const SizedBox(height: 8),
              if (profileUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AuthenticatedDriverImage(
                    url: profileUrl, height: 210, width: double.infinity, fit: BoxFit.contain,
                  ),
                )
              else
                const Text('Sawirka darawalka lama hayo.'),
              const SizedBox(height: 14),
              documentPreview('BUUGGA GAADHIGA', book),
              documentPreview('LICENCE-KA', licence),
              documentPreview('KAADHKA AQOONSIGA', identity),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('XIR'))],
      ),
    );
  }

  Future<void> changeStatus(
    BuildContext context,
    String status,
  ) async {
    final previousStatus = data['status']?.toString() ?? 'pending';
    try {
      if (auth.currentUser?.uid != adminUid) {
        throw Exception('Akoonka maamulka saxda ah kuma jiro.');
      }

      // RTDB status is required by the onlineDrivers security rule.
      // Write it first and never hide a permission/network failure.
      await rtdb.ref('driverStatus/$id')
          .set(status)
          .timeout(const Duration(seconds: 12));

      // When a driver is suspended/rejected, remove their live pin as well.
      if (status != 'approved') {
        await rtdb.ref('onlineDrivers/$id')
            .remove()
            .timeout(const Duration(seconds: 12));
      }

      try {
        await db.collection('drivers').doc(id).update({
          'status': status,
          'online': false,
          'reviewedAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 15));
      } catch (firestoreError) {
        // Keep the two databases consistent if the profile update fails.
        try {
          await rtdb.ref('driverStatus/$id')
              .set(previousStatus)
              .timeout(const Duration(seconds: 8));
        } catch (rollbackError) {
          throw Exception('Firestore wuu fashilmay ($firestoreError), sidoo kale dib-u-celinta RTDB way fashilantay ($rollbackError).');
        }
        rethrow;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Darawalka waxaa loo beddelay: $status. Firebase-yada waa la waafajiyey.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ansixinta darawalka ma dhammaan: $e')),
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
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ((data['profilePhotoUrl']?.toString() ?? '').isNotEmpty)
                ClipOval(child: AuthenticatedDriverImage(
                  url: data['profilePhotoUrl'].toString(), width: 54, height: 54, fit: BoxFit.cover,
                ))
              else
                const CircleAvatar(radius: 27, child: Icon(Icons.person)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Telefoon: ${data['phone'] ?? '—'}'),
                Text('Gaadhi: ${data['vehicle'] ?? '—'}'),
                Text('Nooca: ${data['vehicleType'] ?? '—'}  •  Midab: ${data['vehicleColor'] ?? '—'}'),
                Text('Taariko: ${data['plate'] ?? '—'}'),
              ])),
            ]),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => showDriverDocuments(context),
              icon: const Icon(Icons.folder_open),
              label: const Text('EEG SAWIRRADA IYO DUKUMENTIYADA'),
            ),
            DropdownButtonFormField<String>(
              value: defaultServiceAreas.any((c) => c['id'] == data['cityId'])
                  ? data['cityId']?.toString() : null,
              decoration: const InputDecoration(
                labelText: 'MAGAALADA DARAWALKA',
                border: OutlineInputBorder(),
              ),
              items: defaultServiceAreas.map((city) => DropdownMenuItem<String>(
                value: city['id'].toString(),
                child: Text(city['name'].toString()),
              )).toList(),
              onChanged: auth.currentUser?.uid != adminUid ? null : (value) async {
                if (value == null) return;
                final city = defaultServiceAreas.firstWhere((c) => c['id'] == value);
                try {
                  await db.collection('drivers').doc(id).update({
                    'cityId': value, 'cityName': city['name'], 'online': false,
                  });
                  await rtdb.ref('onlineDrivers/$id').remove();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Darawalka waxaa loo xilsaaray ${city['name']}')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Magaalada lama beddelin: $e')),
                    );
                  }
                }
              },
            ),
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

// CITY-BASED FARE SETTINGS
class FareSettings extends StatelessWidget {
  const FareSettings({super.key});
  @override
  Widget build(BuildContext context) {
    return Card(
      color: card,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('QIIMAHA MAGAALO KASTA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: green)),
          const SizedBox(height: 6),
          const Text('Qiimaha safarku waa masaafada (KM) iyo sugitaanka oo keliya. Lacag bilow safar ma jirto.'),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('serviceAreas').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text('Qiimaha magaalooyinka lama akhrin karo: ${snapshot.error}');
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final cities = [...snapshot.data!.docs];
              cities.sort((a,b) => a.data()['name'].toString().compareTo(b.data()['name'].toString()));
              if (cities.isEmpty) return const Text('Magaalooyinka wali lama diiwaangelin.');
              return Column(children: cities.map((doc) => CityFareEditor(
                key: ValueKey(doc.id), cityId: doc.id,
                cityName: doc.data()['name']?.toString() ?? doc.id,
                farePerKm: (doc.data()['farePerKm'] as num?)?.toDouble() ?? 7000,
                waitingPerMinute: (doc.data()['waitingPerMinute'] as num?)?.toDouble() ?? 500,
              )).toList());
            },
          ),
        ]),
      ),
    );
  }
}

class CityFareEditor extends StatefulWidget {
  final String cityId, cityName;
  final double farePerKm, waitingPerMinute;
  const CityFareEditor({super.key, required this.cityId, required this.cityName, required this.farePerKm, required this.waitingPerMinute});
  @override
  State<CityFareEditor> createState() => _CityFareEditorState();
}

class _CityFareEditorState extends State<CityFareEditor> {
  late final TextEditingController fareController, waitingController;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    fareController = TextEditingController(text: widget.farePerKm.toStringAsFixed(0));
    waitingController = TextEditingController(text: widget.waitingPerMinute.toStringAsFixed(0));
  }
  Future<void> saveCityFare() async {
    final fare = num.tryParse(fareController.text.trim());
    final waiting = num.tryParse(waitingController.text.trim());
    if (fare == null || fare <= 0 || waiting == null || waiting < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geli qiime KM iyo sugitaan oo sax ah.')));
      return;
    }
    setState(() => saving = true);
    try {
      await db.collection('serviceAreas').doc(widget.cityId).update({
        'farePerKm': fare, 'waitingPerMinute': waiting,
        'fareUpdatedAt': FieldValue.serverTimestamp(), 'fareUpdatedBy': auth.currentUser?.uid,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Qiimaha ${widget.cityName} waa la kaydiyey.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Qiimaha lama kaydin: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
  @override
  void dispose() { fareController.dispose(); waitingController.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.black.withOpacity(0.20), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.cityName.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: green, fontSize: 15)),
        const SizedBox(height: 9),
        TextField(controller: fareController, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Qiimaha halkii KM (SLSH)', border: OutlineInputBorder())),
        const SizedBox(height: 9),
        TextField(controller: waitingController, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Sugitaanka halkii daqiiqo (SLSH)', border: OutlineInputBorder())),
        const SizedBox(height: 9),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: saving ? null : saveCityFare,
          child: saving ? const CircularProgressIndicator() : const Text('KAYDI QIIMAHA MAGAALADAN'),
        )),
      ]),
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
