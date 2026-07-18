import 'dart:io';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/StorageService.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EditProfile extends StatefulWidget {
  final UserModel user;
  const EditProfile({super.key, required this.user});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  String _name = '';
  String _bio = '';
  String _university = '';
  File? _image;
  final picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _name = widget.user.name;
    _bio = widget.user.bio;
    _university = widget.user.university_n;
  }

  ImageProvider displayProfileImage() {
    if (_image != null) return FileImage(_image!);
    if (widget.user.profilePicture.isNotEmpty) return NetworkImage(widget.user.profilePicture);
    return const AssetImage('image/profileim.png');
  }

  Future<void> _pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) setState(() => _image = File(pickedFile.path));
  }

  saveProfile() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);
    String profilePictureUrl = widget.user.profilePicture;

    try {
      if (_image != null) {
        String userId = FirebaseAuth.instance.currentUser!.uid;
        profilePictureUrl = await StorageService.uploadProfilePicture(_image!, userId);
      }

      UserModel updatedUser = UserModel(
        id: widget.user.id,
        name: _name,
        profilePicture: profilePictureUrl,
        bio: _bio,
        university_n: _university,
        email: widget.user.email,
        universityId: widget.user.universityId,
        isPrivate: widget.user.isPrivate,
        notificationsEnabled: widget.user.notificationsEnabled,
        followRequests: widget.user.followRequests,
      );

      await DatabaseService.updateUserData(updatedUser);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // خلفية ناعمة
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Edit Profile', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton(
              onPressed: saveProfile,
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildImagePickerSection(),
            const SizedBox(height: 30),
            _buildFormSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerSection() {
    return Center(
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 2)],
            ),
            child: CircleAvatar(
              radius: 65,
              backgroundColor: Colors.grey[200],
              backgroundImage: displayProfileImage(),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 5,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel("Account Information"),
            const SizedBox(height: 20),
            _buildTextField(
              label: "Display Name",
              initialValue: _name,
              icon: Icons.person_outline,
              onSaved: (v) => _name = v!,
              validator: (v) => v!.trim().length < 2 ? 'Name is too short' : null,
            ),
            const SizedBox(height: 20),
            _buildTextField(
              label: "Bio",
              initialValue: _bio,
              icon: Icons.info_outline,
              maxLines: 3,
              maxLength: 100,
              onSaved: (v) => _bio = v!,
            ),
            const SizedBox(height: 20),
            _buildTextField(
              label: "University / Organization",
              initialValue: _university,
              icon: Icons.school_outlined,
              onSaved: (v) => _university = v!,
            ),
            const SizedBox(height: 30),
            _buildHelperText(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2));
  }

  Widget _buildTextField({
    required String label,
    required String initialValue,
    required IconData icon,
    int maxLines = 1,
    int? maxLength,
    FormFieldSetter<String>? onSaved,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      initialValue: initialValue,
      maxLines: maxLines,
      maxLength: maxLength,
      style: const TextStyle(fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.blue, size: 20),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 14),
        floatingLabelStyle: const TextStyle(color: Colors.blue),
        filled: true,
        fillColor: const Color(0xFFF3F7FF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Colors.blue, width: 1)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      ),
      onSaved: onSaved,
      validator: validator,
    );
  }

  Widget _buildHelperText() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: const [
          Icon(Icons.lightbulb_outline, color: Colors.amber, size: 18),
          SizedBox(width: 10),
          Expanded(child: Text("Use a clear photo to help your friends recognize you.", style: TextStyle(fontSize: 12, color: Colors.brown))),
        ],
      ),
    );
  }
}