
import 'package:flutter/material.dart';

void main() {
  runApp(const RyanTaxiApp());
}

class RyanTaxiApp extends StatelessWidget {
  const RyanTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RYAN TAXI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087F5B),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF087F5B),
        foregroundColor: Colors.white,
        title: const Text(
          'RYAN TAXI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.local_taxi,
              size: 85,
              color: Color(0xFF087F5B),
            ),
            const SizedBox(height: 15),
            const Text(
              'KU SOO DHAWOOW RYAN TAXI',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 35),
            roleButton(
              context,
              'RAKAAB',
              Icons.person,
              const PassengerScreen(),
            ),
            roleButton(
              context,
              'DARAWAL',
              Icons.drive_eta,
              const DriverScreen(),
            ),
            roleButton(
              context,
              'MAAMULE',
              Icons.admin_panel_settings,
              const AdminScreen(),
            ),
          ],
        ),
      ),
    );
  }

  Widget roleButton(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: SizedBox(
        width: double.infinity,
        height: 58,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF087F5B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => page),
            );
          },
          icon: Icon(icon),
          label: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class PassengerScreen extends StatelessWidget {
  const PassengerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RAKAAB')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on,
                size: 75,
                color: Color(0xFF087F5B),
              ),
              const Text(
                'HARGEYSA',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Goobtaada GPS ayaa la ogaan doonaa marka adeegga goobta la xiro.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF087F5B),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Raadinta taxi waxay u baahan tahay GPS iyo backend.',
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'RAADI TAXI KUU DHOW',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverScreen extends StatefulWidget {
  const DriverScreen({super.key});

  @override
  State<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends State<DriverScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final vehicleController = TextEditingController();
  final plateController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    vehicleController.dispose();
    plateController.dispose();
    super.dispose();
  }

  Widget input(
    String label,
    IconData icon,
    TextEditingController controller,
    {TextInputType keyboard = TextInputType.text}
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  void submitApplication() {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        vehicleController.text.trim().isEmpty ||
        plateController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fadlan dhammaan meelaha buuxi.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Codsiga waa la diyaariyey'),
        content: const Text(
          'Foomka waa la buuxiyey. Dirista codsiga iyo xaqiijinta OTP waxay u baahan yihiin backend.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('HAGAAG'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DIIWAANGELINTA DARAWALKA')),
      backgroundColor: const Color(0xFFF5F7F6),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(
                Icons.local_taxi,
                size: 65,
                color: Color(0xFF087F5B),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'XOGTA DARAWALKA',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 22),
            input('Magaca oo buuxa', Icons.person, nameController),
            input(
              'Lambarka telefoonka',
              Icons.phone,
              phoneController,
              keyboard: TextInputType.phone,
            ),
            input(
              'Nooca gaadhiga (Toyota Noah)',
              Icons.directions_car,
              vehicleController,
            ),
            input(
              'Lambarka taarikada',
              Icons.confirmation_number,
              plateController,
            ),
            const SizedBox(height: 10),
            const Text(
              'Fiiro gaar ah: Codsiga darawalka waa in maamuluhu ansixiyaa ka hor inta uusan shaqayn.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF087F5B),
                  foregroundColor: Colors.white,
                ),
                onPressed: submitApplication,
                child: const Text(
                  'DIR CODSIGA',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MAAMULAHA')),
      body: const Center(
        child: Text(
          'QAYBTA MAAMULAHA\n\n'
          'Halkan ayaa lagu maamuli doonaa:\n'
          '• Ansixinta darawallada\n'
          '• Darawallada\n'
          '• Rakaabka\n'
          '• Safarrada',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
