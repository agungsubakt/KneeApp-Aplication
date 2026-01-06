import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io'; // Untuk Socket TCP
import 'dart:typed_data'; // Untuk Uint8List
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pressure_history.dart';
import '../services/database_service.dart';

class AppState extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final String _usernameKey = 'username';
  final String _maxPressureKey = 'maxPressure';
  final String _weightKey = 'userWeight';

  // --- Data & State User ---
  String _username = '';
  double _maxPressure = 45406.0; // Default batas (N)
  double _userWeight = 64.0;    // Default berat badan (kg)

  // --- State Aplikasi ---
  bool _isPaused = false; // Status Pause

  // --- Wi-Fi / Socket State ---
  bool _isServerRunning = false;
  bool _isConnected = false; // Client (ESP32) terhubung
  String _serverIP = 'Menunggu IP...';
  ServerSocket? _serverSocket;
  Socket? _clientSocket;
  RawDatagramSocket? _udpSocket;
  final int _tcpPort = 8080; // Port komunikasi
  final int _udpPort = 8081;

  // --- Data Tekanan (Logic Lama & Baru) ---
  double _currentInstantPressure = 0.0; // Tekanan real-time (untuk grafik)
  double _totalAccumulatedPressure = 0.0; // Total Akumulasi (Hanya Puncak)
  
  // -- Variabel Logic Deteksi Puncak (BARU) --
  double _currentStepPeak = 0.0; // Menyimpan nilai tertinggi dalam 1 langkah
  bool _isPressing = false;      // Status apakah sensor sedang ditekan
  final double _noiseThreshold = 5.0; // Ambang batas minimal dianggap tekanan (N)

  final List<PressureDataPoint> _liveData = [];
  double _timeCounter = 0.0;

  // Manajemen Peringatan
  Function(double totalPressure)? onWarningCallback;
  bool _isWarningTriggered = false;

  // --- Getter ---
  String get username => _username;
  double get maxPressure => _maxPressure;
  double get userWeight => _userWeight;
  bool get isServerRunning => _isServerRunning;
  bool get isConnected => _isConnected;
  String get serverIP => _serverIP;
  
  double get currentInstantPressure => _currentInstantPressure;
  double get totalAccumulatedPressure => _totalAccumulatedPressure;
  List<PressureDataPoint> get liveData => _liveData;

  bool get isPaused => _isPaused; 

  AppState() {
    _loadInitialData();
  }

  // --- Inisialisasi & Penyimpanan ---
  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    _username = prefs.getString(_usernameKey) ?? '';
    _userWeight = prefs.getDouble(_weightKey) ?? 64.0;
    _maxPressure = prefs.getDouble(_maxPressureKey) ?? 45406.0;

    calculateMaxPressure(_userWeight); 
    notifyListeners();
  }

  Future<void> saveUsername(String newUsername) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, newUsername);
    _username = newUsername;
    notifyListeners();
  }

  // --- LOGIKA BERAT BADAN ---
  Future<void> setUserWeight(double weight) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_weightKey, weight);
    _userWeight = weight;
    await calculateMaxPressure(weight);
    notifyListeners();
  }

  Future<void> calculateMaxPressure(double weight) async {
      final prefs = await SharedPreferences.getInstance();
      double newMaxPressure;

      if (weight >= 50 && weight <= 59) {
          newMaxPressure = 45406.0;
      } else if (weight >= 60 && weight <= 69) {
          newMaxPressure = 45406.0;
      } else if (weight >= 70 && weight <= 79) {
          newMaxPressure = 45406.0;
      } else if (weight >= 80 && weight <= 89) {
          newMaxPressure = 45406.0;
      } else {
          newMaxPressure = 45406.0; 
      }
      
      _maxPressure = newMaxPressure;
      await prefs.setDouble(_maxPressureKey, _maxPressure);
      notifyListeners(); 
  }

  // --- LOGIKA WI-FI (TCP SERVER) ---
Future<void> startServer() async {
    if (_isServerRunning) return;

    try {
      // 1. Minta Izin Lokasi (WAJIB di Android agar bisa baca IP Wi-Fi)
      var status = await Permission.location.status;
      if (!status.isGranted) {
        await Permission.location.request();
      }

      // 2. Dapatkan IP Address HP
      final info = NetworkInfo();
      var wifiIP = await info.getWifiIP();
      _serverIP = wifiIP ?? 'Cek Koneksi Wi-Fi';

      // 3. Mulai TCP Server (Untuk Data Sensor)
      _serverSocket = await ServerSocket.bind(InternetAddress.anyIPv4, _tcpPort);
      _serverSocket!.listen((Socket client) {
        _handleClientConnection(client);
      });

      // 4. Mulai UDP Discovery (Untuk Auto-Connect ESP32)
      await _startUDPDiscovery();

      _isServerRunning = true;
      notifyListeners();
      debugPrint("Server Start: $_serverIP : $_tcpPort");

    } catch (e) {
      debugPrint("Error starting server: $e");
      _serverIP = "Gagal: Cek Izin Lokasi";
      _isServerRunning = false;
      notifyListeners();
    }
  }

  // Fitur UDP: Menjawab "WHO_IS_SERVER?" dari ESP32
  Future<void> _startUDPDiscovery() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, _udpPort);
      _udpSocket?.broadcastEnabled = true;
      
      debugPrint("UDP Discovery Listening on $_udpPort");

      _udpSocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          Datagram? dg = _udpSocket!.receive();
          if (dg != null) {
            String message = String.fromCharCodes(dg.data).trim();
            // Jika ada yang tanya server...
            if (message == "WHO_IS_SERVER?") {
               String reply = "I_AM_SERVER"; 
               // Balas ke pengirim (ESP32)
               _udpSocket!.send(reply.codeUnits, dg.address, dg.port);
               debugPrint("Menjawab UDP Discovery dari ${dg.address.address}");
            }
          }
        }
      });
    } catch (e) {
      debugPrint("Gagal start UDP: $e");
    }
  }

  // Menangani koneksi TCP yang masuk
  void _handleClientConnection(Socket client) {
    // Putus koneksi lama jika ada (agar single client only)
    if (_clientSocket != null) {
      _clientSocket!.destroy();
    }

    _clientSocket = client;
    _isConnected = true;
    notifyListeners();

    // Dengarkan data yang dikirim ESP32
    client.listen(
      (Uint8List data) {
        final serverResponse = String.fromCharCodes(data);
        // Kadang data datang bertumpuk (misal: "12.5\n13.0\n"), kita split
        List<String> lines = serverResponse.split('\n');
        for (var line in lines) {
          if (line.trim().isNotEmpty) {
             _processIncomingData(line);
          }
        }
      },
      onError: (error) {
        _disconnectClient();
      },
      onDone: () {
        _disconnectClient();
      },
    );
  }

  void _disconnectClient() {
    _clientSocket?.destroy();
    _clientSocket = null;
    _isConnected = false;
    notifyListeners();
  }

  Future<void> stopServer() async {
    _udpSocket?.close(); // Matikan UDP
    _udpSocket = null;
    
    _clientSocket?.destroy(); // Putus Client
    await _serverSocket?.close(); // Matikan TCP Server
    
    _isServerRunning = false;
    _isConnected = false;
    _serverIP = 'Offline';
    notifyListeners();
  }

  void togglePause() {
    _isPaused = !_isPaused; 
    notifyListeners(); 
  }

  // --- FITUR RESET SESI ---
  void resetSession() {
    _totalAccumulatedPressure = 0.0;
    _currentStepPeak = 0.0; // Reset peak sementara
    _isPressing = false;    // Reset status tekan
    _liveData.clear();
    _timeCounter = 0.0;
    _isWarningTriggered = false;
    notifyListeners();
  }

  // --- LOGIKA UTAMA: PROSES DATA (MODIFIKASI: PEAK DETECTION) ---
  void _processIncomingData(String rawData) {
    // 1. Cek Pause
    if (_isPaused) return;

    // Parsing data
    double? incomingForce = double.tryParse(rawData.trim());

    if (incomingForce != null) {
      // --- A. Update Grafik (Selalu update agar grafik tetap jalan) ---
      _currentInstantPressure = incomingForce;
      _timeCounter += 0.1; 
      _liveData.add(PressureDataPoint(_timeCounter, incomingForce));
      
      // Limit data point grafik (Opsional, agar performa terjaga)
      // if (_liveData.length > 500) _liveData.removeAt(0);

      // --- B. Logika Deteksi Puncak & Akumulasi ---
      
      // Jika tekanan di atas ambang batas (sedang menekan)
      if (incomingForce > _noiseThreshold) {
        _isPressing = true;
        if (incomingForce > _currentStepPeak) {
          _currentStepPeak = incomingForce;
        }
      } 
      else {
        if (_isPressing) {
          _totalAccumulatedPressure += _currentStepPeak;
          debugPrint("Langkah Selesai! Menambahkan Peak: $_currentStepPeak ke Total.");

          _currentStepPeak = 0.0;
          _isPressing = false;

          // --- C. Cek Peringatan (Hanya dicek saat akumulasi bertambah) ---
          if (_totalAccumulatedPressure > _maxPressure) {
            if (!_isWarningTriggered) {
              _isWarningTriggered = true;
              
              onWarningCallback?.call(_totalAccumulatedPressure);

              _dbService.insertHistory(PressureHistory(
                pressure: _totalAccumulatedPressure,
                category: 'Batas Akumulasi Terlampaui',
                timestamp: DateTime.now(),
              ));
            }
          }
        }
      }

      notifyListeners();
    }
  }
}