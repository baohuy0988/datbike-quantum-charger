import 'package:flutter/material.dart';
import 'screens/charging_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'services/notification_service.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();

  final controller = AppController();
  await controller.init();

  runApp(QuantumChargeApp(controller: controller));
}

class QuantumChargeApp extends StatelessWidget {
  final AppController controller;

  const QuantumChargeApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isDark = controller.settings.darkMode;
        const seedColor = Color(0xFFFF6B00); // Cam thể thao DatBike

        return MaterialApp(
          title: 'Quantum Charge',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.dark,
            ),
          ),
          home: MainHomePage(controller: controller),
        );
      },
    );
  }
}

class MainHomePage extends StatefulWidget {
  final AppController controller;

  const MainHomePage({super.key, required this.controller});

  @override
  State<MainHomePage> createState() => _MainHomePageState();
}

class _MainHomePageState extends State<MainHomePage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Tính Sạc Pin',
      'Thống Kê Sạc',
      'Cài Đặt',
    ];

    final pages = [
      ChargingScreen(controller: widget.controller),
      StatsScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Thông tin bản quyền',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'Quantum Charge',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(
                  Icons.electric_moped_rounded,
                  size: 40,
                  color: Color(0xFFFF6B00),
                ),
                children: const [
                  Text('Ứng dụng tính thời gian sạc pin cho DatBike Quantum.'),
                  SizedBox(height: 8),
                  Text('Bản quyền © Huỳnh Tấn Bảo Huy'),
                  Text('Email: baohuy0988@gmail.com'),
                ],
              );
            },
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bolt_outlined),
            selectedIcon: Icon(Icons.bolt_rounded),
            label: 'Sạc pin',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Thống kê',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}
