import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 
import '../services/database_service.dart';
import '../models/pressure_history.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dbService = DatabaseService();
    const Color dangerColor = Color(0xFFFF5722);

    return Scaffold(
      backgroundColor: const Color(0xFF1D2635),
      appBar: AppBar(
        title: const Text('Riwayat Beban', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1D2635),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever, color: dangerColor),
            onPressed: () => _confirmClearHistory(context, dbService),
            tooltip: 'Hapus Semua Riwayat',
          ),
        ],
      ),
      body: FutureBuilder<List<PressureHistory>>(
        future: dbService.getHistory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada riwayat yang tersimpan.',
                style: TextStyle(color: Colors.white70, fontSize: 18),
              ),
            );
          }

          final historyList = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(10.0),
            itemCount: historyList.length,
            itemBuilder: (context, index) {
              final history = historyList[index];
              return Card(
                color: const Color(0xFF2C3E50),
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                child: ListTile(
                  leading: const Icon(
                    Icons.warning,
                    color: dangerColor,
                    size: 30,
                  ),
                  title: Text(
                    'Beban Puncak: ${history.pressure.toStringAsFixed(0)} N',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  subtitle: Text(
                    'Kategori: ${history.category}\nWaktu: ${DateFormat('dd MMM yyyy, HH:mm:ss').format(history.timestamp)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _confirmClearHistory(BuildContext context, DatabaseService dbService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Riwayat?'),
        content: const Text('Apakah Anda yakin ingin menghapus semua riwayat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              await dbService.clearHistory();
              if (context.mounted) {
                Navigator.pop(context);
                (context as Element).markNeedsBuild(); 
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}