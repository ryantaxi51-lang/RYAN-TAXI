
import 'package:flutter/material.dart';

void main() {
  runApp(const RyanTaxiApp());
}

const Color green = Color(0xFF00A85A);
const Color dark = Color(0xFF191919);
const Color card = Color(0xFF263238);

class RyanTaxiApp extends StatelessWidget {
  const RyanTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RYAN TAXI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// HOME SCREEN
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      appBar: AppBar(
        backgroundColor: green,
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
            const Icon(Icons.local_taxi, size: 85, color: green),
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
            roleButton(context, 'RAKAAB', Icons.person,
                const PassengerScreen()),
            roleButton(context, 'DARAWAL', Icons.drive_eta,
                const DriverScreen()),
            roleButton(context, 'MAAMULE',
                Icons.admin_panel_settings, const AdminScreen()),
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
            backgroundColor: green,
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

// PASSENGER DASHBOARD - STEP 3
class PassengerScreen extends StatelessWidget {
  const PassengerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: IconButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Menu-ga waa la diyaarinayaa'),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.menu,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome to,',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            'RYAN TAXI',
                            style: TextStyle(
                              color: green,
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ogeysiisyo ma jiraan'),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_none,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(color: Colors.white24),

              // POINTS PROGRESS
              Container(
                margin: const EdgeInsets.all(22),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Points Progress',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: const LinearProgressIndicator(
                        value: 0.064,
                        minHeight: 13,
                        backgroundColor: Colors.white,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(green),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '32 / 500 Points',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                    ),
                  ],
                ),
              ),

              // TAXI SERVICE
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TaxiSearchScreen(),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            width: 125,
                            height: 125,
                            decoration: const BoxDecoration(
                              color: card,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.local_taxi,
                              color: Colors.white,
                              size: 65,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Taxi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 35),

                    // PROMOTION BANNER
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF00C76A),
                            Color(0xFF008B48),
                          ],
                        ),
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'RYAN TAXI',
                                  style: TextStyle(
                                    color: Colors.yellow,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Safar ammaan ah,\ndeeg degdeg ah.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.directions_car,
                            color: Colors.white,
                            size: 75,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 35),
            ],
          ),
        ),
      ),
    );
  }
}

// TAXI SEARCH SCREEN
class TaxiSearchScreen extends StatelessWidget {
  const TaxiSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark,
      appBar: AppBar(
        backgroundColor: dark,
        foregroundColor: Colors.white,
        title: const Text('RYAN TAXI'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on,
                color: green,
                size: 85,
              ),
              const Text(
                'HARGEYSA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'GPS iyo backend ayaa loo baahan yahay '
                          'si loo raadiyo darawallada.',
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

// DRIVER REGISTRATION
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
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
  }) {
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
          'Foomka waa la buuxiyey. Dirista codsiga '
          'iyo xaqiijinta OTP waxay u baahan yihiin backend.',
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
      appBar: AppBar(
        title: const Text('DIIWAANGELINTA DARAWALKA'),
      ),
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
                color: green,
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
              'Codsiga darawalka waa in maamuluhu ansixiyaa '
              'ka hor inta uusan shaqayn.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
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

// ADMIN SCREEN
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MAAMULAHA')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(22),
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
      ),
    );
  }
}
