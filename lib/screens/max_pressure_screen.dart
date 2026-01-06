import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';

class MaxPressureScreen extends StatefulWidget {
  const MaxPressureScreen({super.key});

  @override
  State<MaxPressureScreen> createState() => _MaxPressureScreenState();
}

class _MaxPressureScreenState extends State<MaxPressureScreen> {
  final TextEditingController _weightController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Peta data asumsi konversi (NILAI BARU)

  @override
  void initState() {
    super.initState();
    // Inisialisasi controller dengan nilai berat badan yang tersimpan
    _weightController.text = Provider.of<AppState>(context, listen: false).userWeight.toStringAsFixed(0);
  }

  void _saveWeightAndCalculateLimit() async {
    if (_formKey.currentState!.validate()) {
      final double newWeight = double.parse(_weightController.text);
      
      await Provider.of<AppState>(context, listen: false).setUserWeight(newWeight);
      
      if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Berat badan dan batas beban berhasil diperbarui!'))
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final Color primaryColor = Theme.of(context).primaryColor;
    
    final double calculatedMaxPressure = appState.maxPressure;

    return Scaffold(
      backgroundColor: const Color(0xFF1D2635),
      appBar: AppBar(
        title: const Text('Ambang Batas Beban', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1D2635),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Input Berat Badan
              TextFormField(
                controller: _weightController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Masukkan Berat Badan Anda (kg)',
                  labelStyle: const TextStyle(color: Colors.white70),
                  suffixText: 'kg',
                  prefixIcon: const Icon(Icons.fitness_center, color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF2C3E50),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty || double.tryParse(value) == null) {
                    return 'Mohon masukkan berat badan yang valid.';
                  }
                  final weight = double.parse(value);
                  if (weight < 50 || weight > 99) {
                      return 'Berat badan harus antara 50 kg dan 89 kg.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),

              // Tampilan Nilai Terpilih (Hasil Perhitungan)
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C3E50),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: primaryColor, width: 2),
                ),
                child: Column(
                  children: [
                    const Text('Batas Beban yang Dihitung:', style: TextStyle(color: Colors.white, fontSize: 18)),
                    const SizedBox(height: 5),
                    Text(
                      '${calculatedMaxPressure.toStringAsFixed(0)} N',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '(Dihitung dari Berat Badan ${appState.userWeight.toStringAsFixed(0)} kg)',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Tombol Simpan
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saveWeightAndCalculateLimit,
                  icon: const Icon(Icons.save, color: Colors.white),
                  label: const Text('SIMPAN & HITUNG', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}