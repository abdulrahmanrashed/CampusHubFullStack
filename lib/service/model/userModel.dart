import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String id;
  String name;
  String profilePicture;
  String email;
  String bio;
  String university_n;
  String universityId;
  bool isPrivate;
  bool notificationsEnabled;
  List<String> followRequests;
  List<String> savedPosts;

  UserModel({
    required this.id,
    required this.name,
    required this.profilePicture,
    required this.email,
    required this.bio,
    required this.university_n,
    this.universityId = '',
    this.isPrivate = false,
    this.notificationsEnabled = true,
    this.followRequests = const [],
    this.savedPosts = const [],
  });

  static String _stringField(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null) return '';
    return value.toString();
  }

  static bool _boolField(
    Map<String, dynamic> data,
    String key, {
    required bool defaultValue,
  }) {
    final value = data[key];
    if (value is bool) return value;
    return defaultValue;
  }

  static List<String> _stringListField(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! List) return const [];
    return value.map((e) => e.toString()).toList();
  }

  factory UserModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return UserModel.fromMap(data, id: doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> data, {required String id}) {
    return UserModel(
      id: id,
      name: _stringField(data, 'name'),
      profilePicture: _stringField(data, 'profilePicture'),
      email: _stringField(data, 'email'),
      bio: _stringField(data, 'bio'),
      university_n: _stringField(data, 'university_n'),
      universityId: _stringField(data, 'universityId'),
      isPrivate: _boolField(data, 'isPrivate', defaultValue: false),
      notificationsEnabled: _boolField(
        data,
        'notificationsEnabled',
        defaultValue: true,
      ),
      followRequests: _stringListField(data, 'followRequests'),
      savedPosts: _stringListField(data, 'savedPosts'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'profilePicture': profilePicture,
      'email': email,
      'bio': bio,
      'university_n': university_n,
      'universityId': universityId,
      'isPrivate': isPrivate,
      'notificationsEnabled': notificationsEnabled,
      'followRequests': followRequests,
      'savedPosts': savedPosts,
    };
  }
}
