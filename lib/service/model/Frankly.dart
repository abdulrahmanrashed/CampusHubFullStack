import 'package:cloud_firestore/cloud_firestore.dart';

class Frankly {
  String id;
  String authorId;
  String universityId;
  String text;
  Timestamp timestamp;
  int likes;
  int retweets;

  Frankly({required this.id,required this.authorId,required this.universityId,required this.text,required this.timestamp,required this.likes,required this.retweets});

  factory Frankly.fromDoc(DocumentSnapshot doc){
    return Frankly(
      id: doc.id,
      authorId: doc['authorId'],
      universityId: doc['universityId'],
      text: doc['text'],
      timestamp: doc['timestamp'],
      likes: doc['likes'],
      retweets: doc['retweets'],
    );

  }
}