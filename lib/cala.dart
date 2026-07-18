import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(MaterialApp(home: BillCalculator()));
}

class BillCalculator extends StatefulWidget {
  @override
  _BillCalculatorState createState() => _BillCalculatorState();
}

class _BillCalculatorState extends State<BillCalculator> {
  List<Product> products = [
    Product(name: 'ذرة صغير', price: 1.75),
    Product(name: 'ذرة وسط', price: 2.25),
    Product(name: 'ذرة كبير', price: 3.5),
  ];

  List<Product> selectedProducts = [];
  double total = 0.0;
  TextEditingController paymentController = TextEditingController();
  double change = 0.0;

  @override
  void initState() {
    super.initState();
    loadPrices();
  }

  void addProduct(Product product) {
    setState(() {
      selectedProducts.add(product);
      total += product.price;
    });
  }

  void calculateChange() {
    double paidAmount = double.tryParse(paymentController.text) ?? 0.0;
    setState(() {
      change = paidAmount - total;
    });
  }

  void reset() {
    setState(() {
      selectedProducts.clear();
      total = 0.0;
      paymentController.clear();
      change = 0.0;
    });
  }

  Future<void> savePrices() async {
    final prefs = await SharedPreferences.getInstance();
    final productList = products.map((p) => jsonEncode(p.toMap())).toList();
    await prefs.setStringList('product_prices', productList);
  }

  Future<void> loadPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final savedList = prefs.getStringList('product_prices');
    if (savedList != null) {
      setState(() {
        products = savedList
            .map((item) => Product.fromMap(jsonDecode(item)))
            .toList();
      });
    }
  }

  void openEditPricesDialog() {
    showDialog(
      context: context,
      builder: (context) => EditPricesDialog(
        products: products,
        onPricesUpdated: (updatedProducts) {
          setState(() {
            products = updatedProducts;
          });
          savePrices();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Text('مواصفات الذرة : حبة كاملة و خالية من المواد الجافظة و صحية'),
                GridView.count(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  childAspectRatio: 1.5,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  children: products.map((product) {
                    return ElevatedButton(
                      onPressed: () => addProduct(product),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(product.name, style: TextStyle(fontSize: 20)),
                          SizedBox(height: 5),
                          Text('${product.price} د', style: TextStyle(fontSize: 16)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        
                SizedBox(height: 20),
        
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: selectedProducts.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text(selectedProducts[index].name, style: TextStyle(fontSize: 18)),
                        trailing: Text('${selectedProducts[index].price} د', style: TextStyle(fontSize: 18)),
                      );
                    },
                  ),
                ),
        
                SizedBox(height: 5),
        
                Text('المجموع: ${total.toStringAsFixed(2)} د',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        
                SizedBox(height: 5),
        
                TextField(
                  controller: paymentController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'المبلغ المدفوع',
                    border: OutlineInputBorder(),
                    suffixText: 'د',
                    contentPadding: EdgeInsets.all(16),
                  ),
                  style: TextStyle(fontSize: 18),
                  onChanged: (value) => calculateChange(),
                ),
        
                SizedBox(height: 5),
        
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [5, 10, 20, 50, 0.25, 0.5, 0.75].map((amount) {
                    return ElevatedButton(
                      onPressed: () {
                        setState(() {
                          double current = double.tryParse(paymentController.text) ?? 0.0;
                          double updated = current + amount;
                          paymentController.text = updated.toStringAsFixed(2);
                          calculateChange();
                        });
                      },
                      child: Text(
                        '$amount د',
                        style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        
                SizedBox(height: 5),
        
                Text(
                  'الباقي: ${change.toStringAsFixed(2)} د',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: change >= 0 ? Colors.green : Colors.red,
                  ),
                ),
        
                SizedBox(height: 5),
        
                ElevatedButton(
                  onPressed: reset,
                  child: Text('إعادة تعيين', style: TextStyle(fontSize: 20)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    minimumSize: Size(double.infinity, 60),
                    padding: EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                SizedBox(height: 30,),
        
                ElevatedButton(
                  onPressed: openEditPricesDialog,
                  child: Text('تعديل الأسعار'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
        
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Product {
  final String name;
  final double price;

  Product({required this.name, required this.price});

  Map<String, dynamic> toMap() => {
    'name': name,
    'price': price,
  };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
    name: map['name'],
    price: map['price'],
  );
}

class EditPricesDialog extends StatefulWidget {
  final List<Product> products;
  final Function(List<Product>) onPricesUpdated;

  EditPricesDialog({required this.products, required this.onPricesUpdated});

  @override
  _EditPricesDialogState createState() => _EditPricesDialogState();
}

class _EditPricesDialogState extends State<EditPricesDialog> {
  late List<TextEditingController> controllers;

  @override
  void initState() {
    super.initState();
    controllers = widget.products
        .map((p) => TextEditingController(text: p.price.toString()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('تعديل أسعار المنتجات'),
      content: SingleChildScrollView(
        child: Column(
          children: List.generate(widget.products.length, (index) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: TextField(
                controller: controllers[index],
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: widget.products[index].name,
                  suffixText: 'د',
                  border: OutlineInputBorder(),
                ),
              ),
            );
          }),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            List<Product> updated = [];
            for (int i = 0; i < widget.products.length; i++) {
              double newPrice = double.tryParse(controllers[i].text) ?? widget.products[i].price;
              updated.add(Product(name: widget.products[i].name, price: newPrice));
            }
            widget.onPricesUpdated(updated);

            final prefs = await SharedPreferences.getInstance();
            final productList = updated.map((p) => jsonEncode(p.toMap())).toList();
            await prefs.setStringList('product_prices', productList);

            Navigator.of(context).pop();
          },
          child: Text('حفظ'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('إلغاء'),
        ),
      ],
    );
  }
}
