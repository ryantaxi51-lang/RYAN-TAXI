
import 'package:flutter/material.dart';

void main() {
  runApp(const RyanTaxiApp());
}

const Color navy = Color(0xFF101820);
const Color yellow = Color(0xFFFFC928);
const Color lightNavy = Color(0xFF1C2933);

const List<String> cities = [
  'Hargeysa',
];

class RyanTaxiApp extends StatelessWidget {
  const RyanTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RYAN TAXI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        colorScheme: const ColorScheme.dark(
          primary: yellow,
          secondary: yellow,
          surface: lightNavy,
        ),
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}

// ================= HOME =================

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.local_taxi,
                  size: 85,
                  color: yellow,
                ),
                const SizedBox(height: 15),
                const Text(
                  'RYAN TAXI',
                  style: TextStyle(
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Taxi-gaaga, meel kasta oo Hargeysa ah',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 55),

                RoleButton(
                  title: 'RAKAAB',
                  subtitle: 'Dalbo taxi',
                  icon: Icons.person,
                  onTap: () => openPage(
                    context,
                    const PassengerScreen(),
                  ),
                ),
                const SizedBox(height: 16),

                RoleButton(
                  title: 'DARAWAL',
                  subtitle: 'Shaqo bilow',
                  icon: Icons.local_taxi,
                  onTap: () => openPage(
                    context,
                    const DriverScreen(),
                  ),
                ),
                const SizedBox(height: 16),

                RoleButton(
                  title: 'MAAMULE',
                  subtitle: 'Maamulka RYAN TAXI',
                  icon: Icons.admin_panel_settings,
                  onTap: () => openPage(
                    context,
                    const AdminScreen(),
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

void openPage(BuildContext context, Widget page) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => page),
  );
}

// ================= ROLE BUTTON =================

class RoleButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const RoleButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 90,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: navy,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, size: 34),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 20),
          ],
        ),
      ),
    );
  }
}

// ================= PASSENGER =================

class PassengerScreen extends StatefulWidget {
  const PassengerScreen({super.key});

  @override
  State<PassengerScreen> createState() => _PassengerScreenState();
}

class _PassengerScreenState extends State<PassengerScreen> {
  String? pickupCity;
  String? destinationCity;

  final phoneController = TextEditingController();

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }

  void requestTaxi() {
    if (pickupCity == null ||
        destinationCity == null ||
        phoneController.text.trim().isEmpty) {
      showMessage(context, 'Fadlan buuxi dhammaan xogta.');
      return;
    }

    if (pickupCity == destinationCity) {
      showMessage(context, 'Dooro meelo kala duwan.');
      return;
    }

    showMessage(
      context,
      'Xogta dalabka waa la diyaariyey. '
      'Dalab dhab ah weli lama dirin.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RAKAAB'),
        backgroundColor: lightNavy,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.local_taxi,
            size: 65,
            color: yellow,
          ),
          const SizedBox(height: 12),
          const Text(
            'Xaggee ayaad u socotaa?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 30),

          const Text('Goobta lagaa qaadayo'),
          const SizedBox(height: 8),
          locationDropdown(
            hint: 'Dooro goobta aad joogto',
            onChanged: (value) {
              setState(() => pickupCity = value);
            },
          ),

          const SizedBox(height: 20),
          const Text('Goobta aad u socoto'),
          const SizedBox(height: 8),
          locationDropdown(
            hint: 'Dooro goobta aad u socoto',
            onChanged: (value) {
              setState(() => destinationCity = value);
            },
          ),

          const SizedBox(height: 20),
          const Text('Lambarka telefoonka'),
          const SizedBox(height: 8),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: inputDecoration(
              'Geli lambarkaaga',
              Icons.phone,
            ),
          ),

          const SizedBox(height: 30),
          yellowButton(
            text: 'DALBO TAXI',
            onPressed: requestTaxi,
          ),
          const SizedBox(height: 20),
          const Text(
            'RYAN TAXI — HARGEYSA',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

// ================= DRIVER =================

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final carController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    carController.dispose();
    super.dispose();
  }

  void applyDriver() {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        carController.text.trim().isEmpty) {
      showMessage(context, 'Fadlan buuxi dhammaan xogta.');
      return;
    }

    showMessage(
      context,
      'Codsiga waa la diyaariyey. '
      'Weli looma gudbin maamulka.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DARAWAL'),
        backgroundColor: lightNavy,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.drive_eta,
            color: yellow,
            size: 65,
          ),
          const SizedBox(height: 15),
          const Text(
            'Ku soo biir RYAN TAXI',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Buuxi xogtaada si aad u codsato '
            'in laguu oggolaado darawalnimo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 25),

          const Text('Magaca oo buuxa'),
          const SizedBox(height: 8),
          TextField(
            controller: nameController,
            decoration: inputDecoration(
              'Magacaaga',
              Icons.person,
            ),
          ),

          const SizedBox(height: 18),
          const Text('Telefoonka'),
          const SizedBox(height: 8),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: inputDecoration(
              'Lambarka telefoonka',
              Icons.phone,
            ),
          ),

          const SizedBox(height: 18),
          const Text('Magaalada shaqada'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: lightNavy,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Row(
              children: [
                Icon(Icons.location_on, color: yellow),
                SizedBox(width: 12),
                Text('Hargeysa'),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const Text('Nooca gaadhiga'),
          const SizedBox(height: 8),
          TextField(
            controller: carController,
            decoration: inputDecoration(
              'Tusaale: Toyota Noah',
              Icons.directions_car,
            ),
          ),

          const SizedBox(height: 30),
          yellowButton(
            text: 'DIR CODSIGA',
            onPressed: applyDriver,
          ),
          const SizedBox(height: 18),
          const Text(
            'Darawal cusub wuxuu shaqada bilaabi karaa '
            'marka maamulka RYAN TAXI oggolaado.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60),
          ),
        ],
      ),
    );
  }
}

// ================= ADMIN =================

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MAAMULKA RYAN TAXI'),
        backgroundColor: lightNavy,
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.admin_panel_settings,
              size: 85,
              color: yellow,
            ),
            const SizedBox(height: 20),
            const Text(
              'ADMIN ACCESS',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Akoonka maamulka waxaa abuuri kara '
              'oo keliya milkiilaha RYAN TAXI.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 25),
            const Icon(
              Icons.lock_outline,
              color: yellow,
              size: 35,
            ),
            const SizedBox(height: 10),
            const Text(
              'Gelitaanka maamulka weli lama hawlgelin. '
              'Waxaa loo baahan yahay nidaam ammaan ah '
              'oo backend ah.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ================= SHARED WIDGETS =================

Widget locationDropdown({
  required String hint,
  required ValueChanged<String?> onChanged,
}) {
  return DropdownButtonFormField<String>(
    isExpanded: true,
    decoration: inputDecoration(
      hint,
      Icons.location_on,
    ),
    items: const [
      DropdownMenuItem<String>(
        value: 'Hargeysa',
        child: Text('Hargeysa'),
      ),
    ],
    onChanged: onChanged,
  );
}

InputDecoration inputDecoration(
  String hint,
  IconData icon,
) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: yellow),
    filled: true,
    fillColor: lightNavy,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
  );
}

Widget yellowButton({
  required String text,
  required VoidCallback onPressed,
}) {
  return SizedBox(
    height: 55,
    width: double.infinity,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: yellow,
        foregroundColor: navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
