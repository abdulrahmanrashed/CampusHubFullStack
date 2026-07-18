import 'package:campushub/LogInTo/wrapper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get/get.dart';
class AuthService{
  static final _auth = FirebaseAuth.instance;
  static final _fireStore = FirebaseFirestore.instance;

  static Future<bool> SignUps(String name, String email, String password)async{
    try{
      UserCredential authResult = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      User? signedInUser = authResult.user;

      if (signedInUser != null) {
        await _fireStore.collection('users').doc(signedInUser.uid).set({
          'name': name,
          'email': email,
          'profilePicture': '',
          'bio': '',
          'university_n': '',
          'universityId': '',
          'followedUniversities': <String>[],
          'isPrivate': false,
          'notificationsEnabled': true,
          'followRequests': <String>[],
          'savedPosts': <String>[],
        }).then((_) {
          print("User data saved successfully!");
        }).catchError((e) {
          print("Error saving user data: $e");
        });
        Get.offAll(wrapper());
        return true;
      }
      return false;
    }catch(e){
      print(e);
      return false;
    }
  }

}

final _fireStore = FirebaseFirestore.instance;
final usersRef = _fireStore.collection('users');
final followersRef=_fireStore.collection('followers');
final followingRef=_fireStore.collection('following');
final storageRef = FirebaseStorage.instance.ref();
final postRef = _fireStore.collection('posts');
final feedRefs = _fireStore.collection('feeds');
final likesRef = _fireStore.collection('likes');
final commentLikesRef = _fireStore.collection('commentLikes');
final likesUnRef = _fireStore.collection('likesUn');
final booksRef =_fireStore.collection('books');
final universityRef = _fireStore.collection('universities');
/// University posts live under `universityPosts/{universityId}/userPostsUniversity`.
final universityPostsRef = _fireStore.collection('universityPosts');
@Deprecated('Use universityPostsRef instead')
final postUniversityRef = universityPostsRef;
final franklyUniversityRef = _fireStore.collection('franklyUniversity');
final majorUniversityRef = _fireStore.collection('majorUniversity');
final subscribeUniversityRef = _fireStore.collection('subscribeUniversity');
final chatsRef = _fireStore.collection('chats');
final groupsRef = _fireStore.collection('groups');
final universityFilesRef = _fireStore.collection('university_files');
final professorReviewsRef = _fireStore.collection('professor_reviews');
final universityAnnouncementsRef =
    _fireStore.collection('university_announcements');
final announcementReactionsRef = _fireStore.collection('announcementReactions');