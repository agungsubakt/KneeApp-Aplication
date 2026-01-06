import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'home_screen.dart';
import 'max_pressure_screen.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  
  @override
  void initState() {
    super.initState();
    // Otomatis nyalakan server saat layar dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).startServer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    const Color dangerColor = Color(0xFFFF5722);
    final Color primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: const Color(0xFF1D2635),
      appBar: AppBar(
        title: const Text('Koneksi Wi-Fi (Hotspot)', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1D2635),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const MaxPressureScreen()));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // --- Instruksi ---
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF2C3E50),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber),
              ),
              child: const Column(
                children: [
                  Row(children: [Icon(Icons.wifi_tethering, color: Colors.amber), SizedBox(width: 10), Text("Instruksi Penting", style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold))]),
                  SizedBox(height: 10),
                  Text("1. Nyalakan Hotspot HP Anda.\n2. Pastikan Hotspot Terbuka (Tanpa Sandi).\n3. Alat Akan Otomatis Mencari Sinyal Terkuat.", style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // --- Status Server ---
            const Text("IP Server (HP Anda):", style: TextStyle(color: Colors.white70)),
            Text(appState.serverIP, style: TextStyle(color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text("Port: 8080 (TCP) | 8081 (UDP)", style: TextStyle(color: Colors.white38, fontSize: 12)),
            
            const Spacer(),

            // --- Indikator Koneksi ---
            Icon(
              appState.isConnected ? Icons.wifi : Icons.wifi_off,
              size: 80,
              color: appState.isConnected ? primaryColor : dangerColor,
            ),
            const SizedBox(height: 20),
            Text(
              appState.isConnected ? 'ALAT TERHUBUNG' : 'MENUNGGU ALAT...',
              style: TextStyle(
                color: appState.isConnected ? primaryColor : dangerColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const Spacer(),

            // --- Tombol Masuk ---
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                // REVISI: Membolehkan masuk meski belum konek (untuk testing/cek history)
                // Tapi beri warna beda jika belum konek
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (context) => const HomeScreen())),
                icon: Icon(appState.isConnected ? Icons.arrow_forward : Icons.warning),
                label: Text(
                  appState.isConnected ? "MASUK KE DASHBOARD" : "MASUK TANPA KONEKSI", 
                  style: const TextStyle(color: Colors.white)
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: appState.isConnected ? primaryColor : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}