import 'package:campushub/HomePage/ChatAndGroup/community/home_community.dart';
import 'package:campushub/HomePage/dowfile/allBooksScreen.dart';
import 'package:campushub/HomePage/upload_pdf/myBooksScreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:campushub/HomePage/man/bottomNavigationBar.dart';
import 'package:campushub/HomePage/Post/post.dart';

class Homepage extends StatefulWidget {
  final String currentUserId;
  const Homepage({super.key, required this.currentUserId});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  int index = 0;
  String userName = 'Guest';
  String email = 'Guest';

  @override
  void initState() {
    super.initState();
    print('this is ID USer : ${widget.currentUserId}');
    _getUserDetails();
  }

  _getUserDetails() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        setState(() {
          userName = userDoc['name'] ?? 'Guest';
          email = user.email ?? 'Guest';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    final List<Widget> screens = [
      PostPage(currentUserId: widget.currentUserId),
      AllBooksScreen(currentUserId: widget.currentUserId),
      MyBooksScreen(currentUserId: widget.currentUserId),
      HomeCom(currentUserId: widget.currentUserId),
    ];
    return Scaffold(
      body: screens[index],
      bottomNavigationBar: CustomBottomNavigationBar(
        index: index,
        currentUserId: widget.currentUserId,
        onDestinationSelected: (newIndex) {
          setState(() => index = newIndex);
        },
      ),
    );
  }
  }