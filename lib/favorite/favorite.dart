// import 'package:campushub/service/DatabaseService.dart';
// import 'package:campushub/service/model/Post.dart';
// import 'package:flutter/material.dart';
//
// class FavoritePage extends StatefulWidget {
//   final String currentUserId;
//
//   const FavoritePage({super.key, required this.currentUserId});
//
//   @override
//   _FavoritePageState createState() => _FavoritePageState();
// }
//
// class _FavoritePageState extends State<FavoritePage> {
//   @override
//   void initState() {
//     super.initState();
//     DatabaseService.printAllLikedPosts();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text('Favorite Posts'),
//         centerTitle: true,
//       ),
//       body: FutureBuilder<List<Post>>(
//         future: DatabaseService.getLikedPosts(widget.currentUserId), // <-- جلب المنشورات المفضلة
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           } else if (snapshot.hasError) {
//             return const Center(child: Text("حدث خطأ أثناء تحميل المفضلة"));
//           } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
//             return const Center(child: Text("لا توجد منشورات مفضلة بعد."));
//           }
//
//           List<Post> likedPosts = snapshot.data!;
//
//           return ListView.builder(
//             itemCount: likedPosts.length,
//             itemBuilder: (context, index) {
//               Post post = likedPosts[index];
//
//               return Padding(
//                 padding: const EdgeInsets.all(12.0),
//                 child: Card(
//                   elevation: 4,
//                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//                   child: Padding(
//                     padding: const EdgeInsets.all(16.0),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           post.text,
//                           style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//                         ),
//                         const SizedBox(height: 10),
//                         if (post.image.isNotEmpty)
//                           ClipRRect(
//                             borderRadius: BorderRadius.circular(8),
//                             child: Image.network(post.image),
//                           ),
//                         const SizedBox(height: 10),
//                         Row(
//                           children: [
//                             Icon(Icons.favorite, color: Colors.red),
//                             const SizedBox(width: 4),
//                             Text('${post.likes} Likes'),
//                             const SizedBox(width: 16),
//                             Icon(Icons.repeat),
//                             const SizedBox(width: 4),
//                             Text('${post.retweets} Retweets'),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }
