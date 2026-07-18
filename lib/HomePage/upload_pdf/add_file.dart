import 'dart:io';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/StorageService.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AddFile extends StatefulWidget {
  final String currentUserId;
  const AddFile({super.key, required this.currentUserId});

  @override
  State<AddFile> createState() => _AddFileState();
}

class _AddFileState extends State<AddFile> {
  final _formKey = GlobalKey<FormState>();

  File? _coverImage;
  File? _pdfFile;

  bool _isLoading = false;
  int _adType = 0;
  String _selectedUniversity = '';
  String _selectedCondition = 'جديد';

  final List<String> universities = [
    "الجامعة الأردنية", "جامعة اليرموك", "جامعة مؤتة",
    "الجامعة الأردنية للعلوم والتكنولوجيا", "الجامعة الهاشمية",
    "جامعة آل البيت", "جامعة البلقاء التطبيقية", "جامعة الحسين بن طلال",
    "جامعة الطفيلة التقنية", "الجامعة الألمانية", "جامعة عمان الأهلية",
    "جامعة العلوم التطبيقية", "جامعة فيلادلفيا", "جامعة الإسراء",
    "جامعة البترا", "جامعة الزيتونة", "جامعة جرش الخاصة",
    "جامعة إربد الأهلية", "جامعة الزرقاء", "جامعة الأميرة سمية",
    "جامعة عمان العربية", "جامعة الشرق الأوسط", "جامعة جدارا",
    "الجامعة الأمريكية في مأدبا", "جامعة عجلون الوطنية",
  ];

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _editionController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _editionController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _contactController.dispose();
    _locationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() => _coverImage = File(pickedFile.path));
    }
  }

  Future<void> _pickPdfFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null) {
      setState(() => _pdfFile = File(result.files.first.path!));
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_coverImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى اختيار صورة الغلاف')));
      return;
    }
    if (_selectedUniversity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى اختيار الجامعة')));
      return;
    }
    if (_adType == 2 && _pdfFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى اختيار ملف PDF')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final coverUrl = await StorageService.uploadPdf(_coverImage!, widget.currentUserId);

      String? pdfUrl;
      if (_pdfFile != null) {
        pdfUrl = await StorageService.uploadPdf(_pdfFile!, widget.currentUserId);
      }

      final book = UploadPdf(
        id: '',
        authorId: widget.currentUserId,
        university: _selectedUniversity,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        pdfUrl: pdfUrl,
        coverImageUrl: coverUrl,
        timestamp: Timestamp.now(),
        edition: _editionController.text.trim(),
        priceType: _adType == 0 ? 'free' : (_adType == 1 ? 'paid' : 'free'),
        price: (_adType == 1 && _priceController.text.isNotEmpty) ? double.tryParse(_priceController.text) : 0.0,
        contactNumber: _contactController.text.trim(),
        location: _locationController.text.trim(),
        condition: _selectedCondition,
        isSold: false,
      );

      await DatabaseService.addBook(book);
      if (mounted) Navigator.pop(context);

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حدث خطأ: ${e.toString()}')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('إضافة إعلان جديد', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildLabel("صورة الغلاف"),
              _buildImagePicker(),
              const SizedBox(height: 25),

              _buildLabel("نوع الإعلان"),
              _buildAdTypeSelector(),
              const SizedBox(height: 25),

              _buildLabel("معلومات الجامعة والكتاب"),
              _buildUniversityDropdown(),
              const SizedBox(height: 15),

              _buildTextField(_titleController, "عنوان الكتاب / الملف", Icons.title, true),
              const SizedBox(height: 15),

              Row(
                children: [
                  Expanded(child: _buildConditionDropdown()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildTextField(_editionController, "سنة الطبعة", Icons.calendar_today, false, isNumber: true)),
                ],
              ),

              const SizedBox(height: 15),
              _buildTextField(_descriptionController, "وصف الكتاب", Icons.description, false, maxLines: 3),

              if (_adType == 1) ...[
                const SizedBox(height: 25),
                _buildLabel("السعر"),
                _buildTextField(_priceController, "السعر (دينار)", Icons.money, true, isNumber: true),
              ],

              const SizedBox(height: 25),
              _buildLabel(_adType == 2 ? "تحميل الملف" : "معلومات التواصل"),

              if (_adType == 2)
                _buildPdfPicker()
              else ...[
                _buildTextField(_contactController, "رقم التواصل", Icons.phone, true, isNumber: true),
                const SizedBox(height: 15),
                _buildTextField(_locationController, "المكان / الحي", Icons.location_on, true),
              ],

              const SizedBox(height: 40),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueGrey)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool required, {bool isNumber = false, int maxLines = 1}) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        textAlign: TextAlign.right,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.blueAccent),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        ),
        validator: (value) => (required && (value == null || value.isEmpty)) ? 'هذا الحقل مطلوب' : null,
      ),
    );
  }

  Widget _buildAdTypeSelector() {
    return Row(
      children: [
        _adTypeButton(0, "تبرع", Icons.card_giftcard, Colors.green),
        _adTypeButton(1, "بيع", Icons.sell, Colors.orange),
        _adTypeButton(2, "PDF", Icons.picture_as_pdf, Colors.redAccent),
      ],
    );
  }

  Widget _adTypeButton(int index, String label, IconData icon, Color color) {
    bool isSelected = _adType == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _adType = index),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: isSelected ? color : Colors.grey[300]!),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : Colors.grey),
              Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickCoverImage,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.blueAccent.withOpacity(0.2)),
        ),
        child: _coverImage == null
            ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, size: 40, color: Colors.blueAccent), Text("إضافة صورة الغلاف")])
            : ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(_coverImage!, fit: BoxFit.cover)),
      ),
    );
  }

  Widget _buildUniversityDropdown() {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DropdownButtonHideUnderline(
        child: DropdownButton2<String>(
          isExpanded: true,
          hint: const Text('اختر الجامعة'),
          items: universities.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
          value: _selectedUniversity.isEmpty ? null : _selectedUniversity,
          onChanged: (v) => setState(() => _selectedUniversity = v!),
          buttonStyleData: ButtonStyleData(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            height: 55,
            decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(15)),
          ),
          dropdownSearchData: DropdownSearchData(
            searchController: _searchController,
            searchInnerWidgetHeight: 50,
            searchInnerWidget: Container(
              height: 50,
              padding: const EdgeInsets.all(8),
              child: TextFormField(
                controller: _searchController,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  hintText: 'ابحث عن الجامعة...',
                  hintStyle: const TextStyle(fontSize: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            searchMatchFn: (item, searchValue) => item.value.toString().contains(searchValue),
          ),
        ),
      ),
    );
  }

  Widget _buildConditionDropdown() {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DropdownButtonFormField<String>(
        value: _selectedCondition,
        decoration: InputDecoration(
          labelText: "الحالة",
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        ),
        items: ['جديد', 'مستعمل - ممتاز', 'مستعمل - جيد', 'مستعمل - مقبول'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) => setState(() => _selectedCondition = v!),
      ),
    );
  }

  Widget _buildPdfPicker() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          ElevatedButton(onPressed: _pickPdfFile, child: const Text("اختيار ملف")),
          const SizedBox(width: 10),
          Expanded(child: Text(_pdfFile == null ? "لم يتم اختيار ملف" : "تم اختيار الملف ✅", textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _submitForm,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: const Text('نشر الإعلان الآن', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}