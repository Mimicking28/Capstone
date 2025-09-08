import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddSale extends StatefulWidget {
  const AddSale({super.key});

  @override
  State<AddSale> createState() => _AddSaleState();
}

class _AddSaleState extends State<AddSale> {
  String? selectedWaterType;
  String? selectedSize;
  int quantity = 0;

  final List<String> waterTypes = ["Purified", "Mineral", "Alkaline"];
  final List<String> sizes = ["5L", "10L", "30L"];

  // 💰 Price list per container (adjust as needed)
  final Map<String, Map<String, double>> prices = {
    "Purified": {"5L": 20, "10L": 35, "30L": 90},
    "Mineral": {"5L": 25, "10L": 40, "30L": 100},
    "Alkaline": {"5L": 30, "10L": 45, "30L": 50}, // example: 30L = ₱50
  };

  double get totalPrice {
    if (selectedWaterType == null || selectedSize == null || quantity == 0) {
      return 0;
    }
    return (prices[selectedWaterType]?[selectedSize] ?? 0) * quantity;
  }

  Future<void> saveSaleToDatabase({
    required String waterType,
    required String size,
    required int quantity,
    required double total,
    required String date,
  }) async {
    const String apiUrl = "http://10.0.2.2:5000/sales";

    final response = await http.post(
      Uri.parse(apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "water_type": waterType,
        "size": size,
        "quantity": quantity,
        "total": total,
        "date": date,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Failed to save sale: ${response.body}")),
      );
    }
  }

  void _confirmSale() async {
    if (selectedWaterType == null || selectedSize == null || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Please complete all fields")),
      );
      return;
    }

    final now = DateTime.now();
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
    final double total = totalPrice;

    await saveSaleToDatabase(
      waterType: selectedWaterType!,
      size: selectedSize!,
      quantity: quantity,
      total: total,
      date: formattedDate,
    );

    // ✅ Confirmation Popup
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1B263B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("✅ Sale Confirmed", style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Type: $selectedWaterType", style: const TextStyle(color: Colors.white)),
              Text("Size: $selectedSize", style: const TextStyle(color: Colors.white)),
              Text("Quantity: $quantity", style: const TextStyle(color: Colors.white)),
              Text("Total: ₱${total.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white)),
              Text("Date: $formattedDate", style: const TextStyle(color: Colors.white)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // close popup
                Navigator.pop(context); // go back
              },
              child: const Text("OK", style: TextStyle(color: Colors.blue)),
            ),
          ],
        );
      },
    );

    // Reset fields
    setState(() {
      selectedWaterType = null;
      selectedSize = null;
      quantity = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF021526),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B263B),
        title: const Text("Add Sale"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Water type dropdown
            DropdownButton<String>(
              hint: const Text("Water Type", style: TextStyle(color: Colors.white)),
              value: selectedWaterType,
              dropdownColor: const Color(0xFF1B263B),
              iconEnabledColor: Colors.white,
              isExpanded: true,
              underline: const SizedBox(),
              items: waterTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type, style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedWaterType = value;
                });
              },
            ),
            const SizedBox(height: 20),

            // Size buttons (chips)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: sizes.map((size) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: ChoiceChip(
                    label: Text(size, style: const TextStyle(color: Colors.white)),
                    selected: selectedSize == size,
                    selectedColor: Colors.blue,
                    onSelected: (_) {
                      setState(() {
                        selectedSize = size;
                      });
                    },
                    backgroundColor: const Color(0xFF1B263B),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Quantity counter
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (quantity > 0) quantity--;
                    });
                  },
                  icon: const Icon(Icons.remove_circle, color: Colors.white, size: 40),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text("$quantity", style: const TextStyle(fontSize: 24, color: Colors.white)),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      quantity++;
                    });
                  },
                  icon: const Icon(Icons.add_circle, color: Colors.white, size: 40),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 💰 Total computation
            Text(
              selectedWaterType == null || selectedSize == null || quantity == 0
                  ? "Total: ₱0.00"
                  : "$selectedWaterType - ₱${prices[selectedWaterType]?[selectedSize]?.toStringAsFixed(2)} "
                    "x $quantity = ₱${totalPrice.toStringAsFixed(2)}",
              style: const TextStyle(fontSize: 18, color: Colors.greenAccent),
              textAlign: TextAlign.center,
            ),
            const Spacer(),

            // Confirm + Cancel buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  ),
                  onPressed: _confirmSale,
                  child: const Text("Confirm"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text("Cancel"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
