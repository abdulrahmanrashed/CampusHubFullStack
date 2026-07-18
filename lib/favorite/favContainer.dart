// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:campushub/service/DatabaseService.dart';
// import 'package:campushub/service/model/Post.dart';
// import 'package:campushub/service/model/userModel.dart';
// import 'package:flutter/material.dart';
// import 'package:readmore/readmore.dart';
//
// class FavContainer extends StatefulWidget {
//   final Post post;
//   final UserModel author;
//   final String currentUserId;
//
//   const FavContainer({super.key, required this.post, required this.author, required this.currentUserId});
//
//   @override
//   State<FavContainer> createState() => _FavContainerState();
// }
//
// class _FavContainerState extends State<FavContainer> {
//   int _likesCount = 0;
//   bool _isLiked = false;
//
//   initPostLikes() async {
//     bool isLiked = await DatabaseService.isLiked(widget.currentUserId, widget.post);
//     if (mounted) {
//       setState(() {
//         _isLiked = isLiked;
//       });
//     }
//   }
//
//   likePost() {
//     if (_isLiked) {
//       DatabaseService.unlikePost(widget.currentUserId, widget.post);
//       setState(() {
//         _isLiked = false;
//         _likesCount--;
//       });
//     } else {
//       DatabaseService.likePost(widget.currentUserId, widget.post);
//       setState(() {
//         _isLiked = true;
//         _likesCount++;
//       });
//     }
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     _likesCount = widget.post.likes;
//     initPostLikes();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 5.0),
//       child: Container(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             SizedBox(height: 15),
//             ReadMoreText(widget.post.text,
//               style: TextStyle(fontSize: 15),
//               moreStyle: TextStyle(color: Colors.blue),
//               lessStyle: TextStyle(color: Colors.red),
//             ),
//             widget.post.image.isEmpty
//                 ? SizedBox.shrink()
//                 : Column(
//               children: [
//                 SizedBox(height: 15),
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(10),
//                   child: CachedNetworkImage(
//                     imageUrl: widget.post.image,
//                     height: 250,
//                     width: double.infinity,
//                     fit: BoxFit.cover,
//                     placeholder: (context, url) => Container(
//                       height: 250,
//                       color: Colors.grey[200],
//                       child: Center(child: CircularProgressIndicator()),
//                     ),
//                     errorWidget: (context, url, error) => Container(
//                       height: 250,
//                       color: Colors.grey[300],
//                       child: Center(child: Icon(Icons.error, color: Colors.red)),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Row(
//                   children: [
//                     IconButton(
//                       onPressed: () {
//                         likePost();
//                       },
//                       icon: Icon(
//                         _isLiked ? Icons.favorite : Icons.favorite_border,
//                         color: _isLiked ? Colors.red : Colors.black,
//                       ),
//                     ),
//                     Text(_likesCount.toString() + ' Likes'),
//                   ],
//                 ),
//                 Row(
//                   children: [
//                     IconButton(onPressed: () {}, icon: Icon(Icons.comment_outlined)),
//                     Text('Comment'),
//                   ],
//                 ),
//                 Row(
//                   children: [
//                     IconButton(onPressed: () {}, icon: Icon(Icons.repeat)),
//                     Text(widget.post.retweets.toString() + ' Retweets'),
//                   ],
//                 ),
//               ],
//             ),
//             Divider(),
//           ],
//         ),
//       ),
//     );
//   }
// }
