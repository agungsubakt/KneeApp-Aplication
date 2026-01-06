import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math'; // Untuk perhitungan max/min
import 'package:fl_chart/fl_chart.dart';
import 'package:audioplayers/audioplayers.dart'; 

// Pastikan import ini sesuai dengan struktur folder Anda
import '../providers/app_state.dart';
import 'login_screen.dart';
import 'max_pressure_screen.dart';
import 'history_screen.dart';
import 'connection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer(); 
  
  // Controller untuk menggeser grafik secara otomatis
  final ScrollController _scrollController = ScrollController(); 

  // --- KONFIGURASI PENTING GRAFIK ---
  // Kita kunci nilai maksimum Y agar skala kiri (fixed) dan kanan (gerak) SAMA.
  // Jika tidak sama, garis grid tidak akan nyambung.
  final double _fixedMaxY = 2000.0; 

  // --- Logika Peringatan (Pop-up & Suara) ---
  void _showWarningPopup(BuildContext context, double currentTotalPressure) async {
    try {
      await _audioPlayer.play(AssetSource('sounds/warning.mp3'), volume: 2.0); 
    } catch (e) {
      debugPrint('Gagal memutar suara: $e');
    }

    if (!mounted) return; // Cek mounted agar tidak error

    showDialog(
      context: context,
      builder: (BuildContext context) {
        final maxP = Provider.of<AppState>(context, listen: false).maxPressure;
        return AlertDialog(
          backgroundColor: const Color(0xFF2C3E50), // Warna Card Navy
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 32),
              SizedBox(width: 10),
              Expanded(
                child: Text('PERINGATAN!', 
                        style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 20)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Akumulasi beban puncak telah melampaui batas aman.',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              Text('Total: ${currentTotalPressure.toStringAsFixed(0)} N', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text('Batas: ${maxP.toStringAsFixed(0)} N', style: const TextStyle(color: Colors.white70)),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('MENGERTI', style: TextStyle(color: Color(0xFF4CAF50), fontWeight: FontWeight.bold)),
              onPressed: () {
                _audioPlayer.stop(); 
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    // Mendaftarkan callback peringatan setelah widget dibuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = Provider.of<AppState>(context, listen: false);
      appState.onWarningCallback = (totalPressure) {
        if (mounted) {
          _showWarningPopup(context, totalPressure);
        }
      };
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose(); 
    _scrollController.dispose(); // Wajib didispose untuk mencegah memory leak
    
    // Bersihkan callback di provider saat keluar halaman
    // Gunakan try-catch atau listen:false di dalam dispose terkadang tricky, 
    // tapi cara ini aman jika widget tree masih valid.
    // Opsi aman: biarkan saja null check di AppState menangani jika null.
    super.dispose();
  }

  // --- Drawer (Menu Samping) ---
  Widget _buildDrawer(BuildContext context, AppState appState) {
    final primaryColor = Theme.of(context).primaryColor;
    return Drawer(
      backgroundColor: const Color(0xFF1D2635),
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF2C3E50)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 50, color: primaryColor),
                const SizedBox(height: 8),
                Text('KneeApp', style: TextStyle(color: primaryColor, fontSize: 24, fontWeight: FontWeight.bold)),
                Text('User: ${appState.username}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.wifi_tethering, color: Colors.blue),
            title: const Text('Koneksi Wi-Fi', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ConnectionScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.speed, color: Colors.amber),
            title: const Text('Batas Beban', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const MaxPressureScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.history, color: Colors.teal),
            title: const Text('Riwayat', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
            },
          ),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.exit_to_app, color: Color(0xFFFF5722)),
            title: const Text('Logout', style: TextStyle(color: Color(0xFFFF5722))),
            onTap: () async {
              Navigator.pop(context);
              await appState.stopServer();
              await appState.saveUsername(''); 
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // --- CHART BAGIAN KIRI (SUMBU Y FIXED / DIAM) ---
  // Fungsi ini hanya menggambar angka-angka di sebelah kiri
  LineChartData _buildLeftAxisData() {
    return LineChartData(
      minY: 0,
      maxY: _fixedMaxY, // Skala Y harus sama dengan grafik kanan
      minX: 0, 
      maxX: 1, // Dummy range X
      lineTouchData: const LineTouchData(enabled: false),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        // Grid horizontal harus sama persis intervalnya dengan grafik kanan
        horizontalInterval: 500, 
        getDrawingHorizontalLine: (_) => const FlLine(color: Colors.white10, strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        show: true,
        // HANYA TAMPILKAN JUDUL KIRI (Left Titles)
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 45, // Lebar area untuk angka
            interval: 500,
            getTitlesWidget: (value, meta) {
              if (value % 500 != 0) return const SizedBox.shrink();
              return Text('${value.toInt()}', style: const TextStyle(color: Colors.white54, fontSize: 10));
            },
          ),
        ),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [], // Tidak ada data garis di sini, hanya sumbu
    );
  }

  // --- CHART BAGIAN KANAN (GRAFIK BERGERAK / SCROLLABLE) ---
  // Fungsi ini menggambar garis grafik tanpa angka di sumbu Y
  LineChartData _buildScrollingChartData(AppState appState, Color color) {
    final data = appState.liveData;
    
    // Tentukan lebar data X agar grafik bisa di-scroll
    double minX = 0;
    double maxX = 50; // Default view window
    
    if (data.isNotEmpty) {
      minX = data.first.time;
      maxX = data.last.time;
    }

    return LineChartData(
      minY: 0,
      maxY: _fixedMaxY, // Skala Y harus sama dengan grafik kiri
      minX: minX,
      maxX: maxX,
      clipData: const FlClipData.all(), // Potong garis yang keluar area
      lineTouchData: const LineTouchData(enabled: false), // Nonaktifkan sentuh agar performa lancar
      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        getDrawingVerticalLine: (_) => const FlLine(color: Colors.white10, strokeWidth: 1),
        horizontalInterval: 500, // Interval harus sama dengan kiri
        getDrawingHorizontalLine: (_) => const FlLine(color: Colors.white10, strokeWidth: 1),
      ),
      // SEMBUNYIKAN SEMUA JUDUL/ANGKA DI SINI (Karena sudah ada di grafik kiri)
      titlesData: const FlTitlesData(show: false), 
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: data.map((point) => FlSpot(point.time, point.pressure)).toList(),
          isCurved: true,
          curveSmoothness: 0.2, 
          color: color,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [color.withOpacity(0.3), color.withOpacity(0.0)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  // --- MAIN BUILD ---
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final Color primaryColor = Theme.of(context).primaryColor;
    const Color dangerColor = Color(0xFFFF5722);
    
    // Data Akumulasi
    final double currentTotal = appState.totalAccumulatedPressure;
    final double limit = appState.maxPressure;
    final bool isOverLimit = currentTotal > limit;
    final double progressPercent = limit == 0 ? 0 : (currentTotal / limit).clamp(0.0, 1.0);
    final bool isPaused = appState.isPaused;

    // --- LOGIKA AUTO SCROLL ---
    // Jika tidak dipause dan ada data, geser scroll ke paling kanan
    if (!isPaused && appState.liveData.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          // Melompat ke ujung kanan list grafik
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1D2635),
      appBar: AppBar(
        title: const Text('Monitoring Beban', style: TextStyle(color: Colors.white, fontSize: 18)),
        backgroundColor: const Color(0xFF1D2635),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Tombol Pause/Play
          IconButton(
            icon: Icon(
              isPaused ? Icons.play_circle_fill : Icons.pause_circle_filled,
              color: isPaused ? Colors.greenAccent : Colors.amber,
              size: 28,
            ),
            tooltip: isPaused ? 'Lanjutkan' : 'Jeda',
            onPressed: () {
              appState.togglePause();
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isPaused ? 'Monitoring Dilanjutkan ▶️' : 'Monitoring Dijeda ⏸️'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: isPaused ? Colors.green : Colors.orange,
                ),
              );
            },
          ),
          // Tombol Reset
          IconButton(
            icon: const Icon(Icons.restart_alt, color: Colors.white70),
            tooltip: 'Reset Sesi',
            onPressed: () {
              appState.resetSession();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sesi latihan direset.')),
              );
            },
          ),
        ],
      ),
      drawer: _buildDrawer(context, appState),
      
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            
            // --- KARTU 1: AKUMULASI BEBAN (PUNCAK) ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF2C3E50),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isOverLimit ? dangerColor : Colors.transparent, 
                  width: 2
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))
                ],
              ),
              child: Column(
                children: [
                  const Text("AKUMULASI PUNCAK (N)", 
                    style: TextStyle(color: Colors.white54, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                    currentTotal.toStringAsFixed(0),
                    style: TextStyle(
                      fontSize: 56, 
                      fontWeight: FontWeight.w900,
                      color: isOverLimit ? dangerColor : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text("Batas Aman: ${limit.toStringAsFixed(0)} N", 
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.w500)),
                  
                  const SizedBox(height: 20),
                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progressPercent,
                      minHeight: 12,
                      backgroundColor: Colors.black26,
                      color: isOverLimit ? dangerColor : primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text("${(progressPercent * 100).toStringAsFixed(0)}% dari kapasitas", 
                    style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // --- KARTU 2: GRAFIK REALTIME (FIXED Y-AXIS + SCROLLING X-AXIS) ---
            const Text("Grafik Realtime", 
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            Container(
              height: 200,
              padding: const EdgeInsets.only(top: 10, right: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF2C3E50),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  // 1. BAGIAN KIRI (SUMBU Y YANG DIAM)
                  SizedBox(
                    width: 45, // Lebar area angka di kiri
                    child: LineChart(
                      _buildLeftAxisData(),
                    ),
                  ),

                  // 2. BAGIAN KANAN (GRAFIK YANG BERGERAK)
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      // ClampingScrollPhysics membuat scroll tidak "membal" berlebihan
                      physics: const ClampingScrollPhysics(), 
                      child: SizedBox(
                        height: 200,
                        // LEBAR DINAMIS:
                        // Lebar grafik bertambah seiring banyaknya data.
                        // Minimal selebar layar agar tidak jelek saat data kosong.
                        // Angka '20.0' adalah jarak per titik data (bisa diubah agar lebih rapat/renggang)
                        width: max(
                          MediaQuery.of(context).size.width - 90, 
                          appState.liveData.length * 5.0 
                        ),
                        child: LineChart(
                          _buildScrollingChartData(appState, primaryColor),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // --- INFO KONEKSI ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.wifi, color: appState.isConnected ? primaryColor : Colors.white24, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        appState.isConnected ? "Alat Terhubung" : "Menunggu Alat...",
                        style: TextStyle(color: appState.isConnected ? Colors.white : Colors.white38),
                      ),
                    ],
                  ),
                  if (appState.currentInstantPressure > 0)
                    Text("Live: ${appState.currentInstantPressure.toStringAsFixed(1)} N", 
                         style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}