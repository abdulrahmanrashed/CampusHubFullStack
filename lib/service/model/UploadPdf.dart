import 'package:cloud_firestore/cloud_firestore.dart';

// class UploadPdf {
//   String id;
//   String authorId;
//   String universities;
//   String nameOfTheMaterial;
//   String description;
//   String theBooks;
//   Timestamp timestamp;
//   String number;
//   String unity;
//
//   UploadPdf({
//     required this.id,
//     required this.authorId,
//     required this.universities,
//     required this.nameOfTheMaterial,
//     required this.description,
//     required this.theBooks,
//     required this.timestamp,
//     required this.number,
//     required this.unity,
//   });
//
//   factory UploadPdf.fromDoc(DocumentSnapshot doc) {
//     return UploadPdf(
//       id: doc.id,
//       authorId: doc['authorId'],
//       universities: doc['universities'],
//       nameOfTheMaterial: doc['nameOfTheMaterial'],
//       description: doc['description'],
//       theBooks:doc['theBooks'],
//       timestamp: doc['timestamp'],
//       number: doc['number'],
//       unity: doc['unity'],
//     );
//   }
// }

class UploadPdf {
  String id;
  String authorId;
  String university;
  String title;
  String description;
  String? pdfUrl;
  String coverImageUrl;
  Timestamp timestamp;
  String edition;
  String priceType;
  double? price;
  String contactNumber;
  String location;
  String condition;
  bool isSold;

  UploadPdf({
    required this.id,
    required this.authorId,
    required this.university,
    required this.title,
    required this.description,
    this.pdfUrl,
    required this.coverImageUrl,
    required this.timestamp,
    required this.edition,
    required this.priceType,
    this.price,
    required this.contactNumber,
    required this.location,
    required this.condition,
    this.isSold = false,
  });

  factory UploadPdf.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return UploadPdf(
      id: doc.id,
      authorId: data['authorId'] ?? '',
      university: data['university'] ?? 'غير محدد',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      pdfUrl: data['pdfUrl'],
      coverImageUrl: data['coverImageUrl'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      edition: data['edition'] ?? '',
      priceType: data['priceType'] ?? 'free',
      price: data['price']?.toDouble(),
      contactNumber: data['contactNumber'] ?? '',
      location: data['location'] ?? '',
      condition: data['condition'] ?? '',
      isSold: data['isSold'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'university': university,
      'title': title,
      'description': description,
      'pdfUrl': pdfUrl,
      'coverImageUrl': coverImageUrl,
      'timestamp': timestamp,
      'edition': edition,
      'priceType': priceType,
      'price': price,
      'contactNumber': contactNumber,
      'location': location,
      'condition': condition,
      'isSold': isSold,
    };
  }
}