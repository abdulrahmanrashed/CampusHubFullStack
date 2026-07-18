import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/friends/friend.dart';
import 'package:campushub/HomePage/Chat/chats_inbox_page.dart';
import 'package:campushub/HomePage/Post/saved_posts_page.dart';
import 'package:campushub/profile/profile.dart';
import 'package:campushub/service/model/userModel.dart';
import 'package:campushub/ai/ai_gem.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Navbar extends StatelessWidget {
  final String username;
  final String email;
  final String currentUserId;
  final String visitedUserId;

  const Navbar({
    super.key,
    required this.username,
    required this.email,
    required this.currentUserId,
    required this.visitedUserId,
  });

  @override
  Widget build(BuildContext context) {
    signOut() async {
      await FirebaseAuth.instance.signOut();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(visitedUserId)
          .snapshots(),
      builder: (BuildContext context, AsyncSnapshot<DocumentSnapshot> snapshot) {
        if (!snapshot.hasData) {
          return Drawer(
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        UserModel userModel = UserModel.fromDoc(snapshot.data!);

        return Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(
                  userModel.name,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                accountEmail: Text(email),
                currentAccountPicture: userModel.profilePicture.isEmpty
                    ? CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.white,
                  child: Image.asset('image/profileim.png'),
                )
                    : CachedNetworkImage(
                  imageUrl: userModel.profilePicture,
                  imageBuilder: (context, imageProvider) => CircleAvatar(
                    radius: 40,
                    backgroundImage: imageProvider,
                  ),
                  placeholder: (context, url) => CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.grey[200],
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  errorWidget: (context, url, error) => CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.error, color: Colors.red),
                  ),
                ),
                decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('image/profile.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
              ),
              ListTile(
                leading: SizedBox(
                  height: 20,
                  width: 20,
                  child: Image(image: AssetImage('image/user.png')),
                ),
                title: Text('My Profile'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => Profile(
                      currentUserId: currentUserId,
                      visitedUserId: visitedUserId,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.chat_bubble_outline_rounded),
                title: Text('Messages'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatsInboxPage(
                      currentUserId: currentUserId,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.group_outlined),
                title: Text('Friends'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>Friend(currentUserId: currentUserId),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.bookmark_outline_rounded),
                title: const Text('Saved Posts'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SavedPostsPage(
                        currentUserId: currentUserId,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: SizedBox(
                  height: 28,
                  width: 28,
                  child: Image.asset('image/ai.png'),
                ),
                title: Text('CampusAI'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => Chatbot()),
                  );
                },
              ),
              Divider(),
              ListTile(
                leading: Icon(Icons.share),
                title: Text('Share'),
                onTap: () => print('click Share'),
              ),
              Divider(),
              ListTile(
                leading: Icon(Icons.login_outlined),
                title: Text('Logout'),
                onTap: () => signOut(),
              ),
            ],
          ),
        );
      },
    );
  }
}

