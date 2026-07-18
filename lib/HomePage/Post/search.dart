import 'package:campushub/profile/profile.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class Search extends StatefulWidget {
  final String currentUserId;
  const Search({super.key, required this.currentUserId});

  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  Future<QuerySnapshot>? _users;
  final TextEditingController _searchController = TextEditingController();

  void clearSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _searchController.clear());
    setState(() {
      _users = null;
    });
  }

  Widget buildUserTile(UserModel user) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blueAccent.withOpacity(0.2), width: 2),
          ),
          child: user.profilePicture.isEmpty
              ? const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFFF0F2F5),
            backgroundImage: AssetImage('image/profileim.png'),
          )
              : CircleAvatar(
            radius: 28,
            backgroundImage: NetworkImage(user.profilePicture),
          ),
        ),
        title: Text(
          user.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          "عرض الملف الشخصي",
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 18, color: Colors.blueAccent),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Profile(
                currentUserId: widget.currentUserId,
                visitedUserId: user.id,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 80,
        title: Container(
          height: 50,
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: TextField(
            controller: _searchController,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(color: Colors.black87, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'ابحث عن زملائك...',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: const Icon(Icons.search_rounded, color: Colors.blueAccent),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.cancel_rounded, color: Colors.grey),
                onPressed: clearSearch,
              )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.blueAccent, width: 1),
              ),
            ),
            onChanged: (input) {
              setState(() {
                if (input.trim().isNotEmpty) {
                  _users = DatabaseService.searchUsers(input.trim());
                } else {
                  _users = null;
                }
              });
            },
          ),
        ),
      ),
      body: _users == null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'animation/search_user.json',
              width: 250,
              height: 250,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            Text(
              "اكتشف أشخاصاً جدد في مجتمعك",
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      )
          : FutureBuilder(
        future: _users,
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
          }
          if (!snapshot.hasData || snapshot.data.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_search_rounded, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 10),
                  const Text('عذراً، لا يوجد مستخدم بهذا الاسم', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 10, bottom: 20),
            itemCount: snapshot.data.docs.length,
            itemBuilder: (BuildContext context, int index) {
              UserModel user = UserModel.fromDoc(snapshot.data.docs[index]);
              if (user.id == widget.currentUserId) return const SizedBox.shrink();
              return buildUserTile(user);
            },
          );
        },
      ),
    );
  }
}