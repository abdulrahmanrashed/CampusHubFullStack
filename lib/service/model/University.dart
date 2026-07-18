import 'package:cloud_firestore/cloud_firestore.dart';

class University {
  String id;
  String universityName;
  String universityPicture;
  String location;
  String bio;
  Timestamp timestamp;

  University({
    required this.id,
    required this.universityName,
    required this.universityPicture,
    required this.location,
    required this.bio,
    required this.timestamp,
  });

  factory University.fromDoc(DocumentSnapshot doc) {
    return University(
      id: doc.id,
      universityName: doc['university_name'],
      universityPicture: doc['university_picture'],
      location: doc['location'],
      bio: doc['bio'],
      timestamp: doc['timestamp'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'university_name': universityName,
      'university_picture': universityPicture,
      'location': location,
      'bio': bio,
      'timestamp': timestamp,
    };
  }
}