import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final mortgageProvider = MortgageProvider();
  await mortgageProvider.loadLoanData();

  runApp(
    ChangeNotifierProvider<MortgageProvider>.value(
      value: mortgageProvider,
      child: const MyApp(),
    ),
  );
}

class Mortgage {
  final double amount;
  final int years;
  final double rate;

  const Mortgage({
    this.amount = 100000.0,
    this.years = 30,
    this.rate = 0.035,
  });

  double monthlyPayment() {
    final monthlyRate = rate / 12;
    final months = years * 12;

    if (monthlyRate == 0) {
      return amount / months;
    }

    final discountFactor = pow(1 / (1 + monthlyRate), months).toDouble();
    return amount * monthlyRate / (1 - discountFactor);
  }

  double totalPayment() {
    return monthlyPayment() * years * 12;
  }

  String formattedAmount() {
    return '\$${amount.toStringAsFixed(2)}';
  }

  String formattedMonthlyPayment() {
    return '\$${monthlyPayment().toStringAsFixed(2)}';
  }

  String formattedTotalPayment() {
    return '\$${totalPayment().toStringAsFixed(2)}';
  }

  String formattedRate() {
    return '${(rate * 100).toStringAsFixed(1)}%';
  }
}

class MortgageProvider extends ChangeNotifier {
  static const String amountKey = 'loan_amount';
  static const String yearsKey = 'loan_years';
  static const String rateKey = 'loan_rate';

  Mortgage _mortgage = const Mortgage();

  Mortgage get mortgage {
    return _mortgage;
  }

  Future<void> loadLoanData() async {
    final prefs = await SharedPreferences.getInstance();

    _mortgage = Mortgage(
      amount: prefs.getDouble(amountKey) ?? 100000.0,
      years: prefs.getInt(yearsKey) ?? 30,
      rate: prefs.getDouble(rateKey) ?? 0.035,
    );

    notifyListeners();
  }

  Future<void> updateMortgage({
    required double amount,
    required int years,
    required double rate,
  }) async {
    _mortgage = Mortgage(
      amount: amount,
      years: years,
      rate: rate,
    );

    notifyListeners();
    await saveLoanData();
  }

  Future<void> saveLoanData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(amountKey, _mortgage.amount);
    await prefs.setInt(yearsKey, _mortgage.years);
    await prefs.setDouble(rateKey, _mortgage.rate);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MortgageSummaryScreen(),
    );
  }
}

class MortgageSummaryScreen extends StatelessWidget {
  const MortgageSummaryScreen({super.key});

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          SizedBox(
            width: 165,
            child: Text(
              label,
              style: const TextStyle(fontSize: 18),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 18),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mortgage = context.watch<MortgageProvider>().mortgage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MortgageV0'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(30, 30, 30, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            infoRow('Amount', mortgage.formattedAmount()),
            infoRow('Years', '${mortgage.years}'),
            infoRow('Interest Rate', mortgage.formattedRate()),
            const Divider(
              color: Colors.red,
              thickness: 3,
            ),
            const SizedBox(height: 10),
            infoRow('Monthly Payment', mortgage.formattedMonthlyPayment()),
            infoRow('Total Payment', mortgage.formattedTotalPayment()),
            const Spacer(),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return const ModifyScreen();
                      },
                    ),
                  );
                },
                child: const Text('MODIFY DATA'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class ModifyScreen extends StatefulWidget {
  const ModifyScreen({super.key});

  @override
  State<ModifyScreen> createState() {
    return _ModifyScreenState();
  }
}

class _ModifyScreenState extends State<ModifyScreen> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController rateController = TextEditingController();

  int selectedYears = 30;

  @override
  void initState() {
    super.initState();

    final mortgage = context.read<MortgageProvider>().mortgage;

    selectedYears = mortgage.years;
    amountController.text = mortgage.amount.toStringAsFixed(2);
    rateController.text = mortgage.rate.toStringAsFixed(3);
  }

  @override
  void dispose() {
    amountController.dispose();
    rateController.dispose();
    super.dispose();
  }

  Future<void> done() async {
    final amount = double.tryParse(amountController.text.trim()) ?? 100000.0;
    final rate = double.tryParse(rateController.text.trim()) ?? 0.035;

    await context.read<MortgageProvider>().updateMortgage(
          amount: amount,
          years: selectedYears,
          rate: rate,
        );

    if (mounted) {
      Navigator.pop(context);
    }
  }

  Widget yearOption(int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<int>(
          value: value,
          groupValue: selectedYears,
          activeColor: Colors.pink,
          onChanged: (int? newValue) {
            if (newValue != null) {
              setState(() {
                selectedYears = newValue;
              });
            }
          },
        ),
        Text(
          '$value',
          style: const TextStyle(fontSize: 18),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MortgageV0'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(30, 30, 30, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(
                  width: 120,
                  child: Text(
                    'Years',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
                yearOption(10),
                yearOption(15),
                yearOption(30),
              ],
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                const SizedBox(
                  width: 120,
                  child: Text(
                    'Amount',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                const SizedBox(
                  width: 120,
                  child: Text(
                    'Interest Rate',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: rateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 45),
            Center(
              child: ElevatedButton(
                onPressed: done,
                child: const Text('DONE'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}