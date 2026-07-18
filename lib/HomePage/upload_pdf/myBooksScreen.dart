import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/HomePage/Post/add_post.dart';
import 'package:campushub/HomePage/dowfile/details_book.dart';
import 'package:campushub/HomePage/upload_pdf/add_file.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
class MyBooksScreen extends StatelessWidget {
  final String currentUserId;
  const MyBooksScreen({super.key, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 150.0,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text("مكتبتي الخاصة",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo, Colors.blueAccent],
                  ),
                ),
                child: Opacity(
                  opacity: 0.2,
                  child: Icon(Icons.collections_bookmark, size: 100, color: Colors.white),
                ),
              ),
            ),
          ),

          StreamBuilder<List<UploadPdf>>(
            stream: DatabaseService.getUserBooksStream(currentUserId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return SliverFillRemaining(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.library_add, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      const Text("لم تقم بإضافة أي كتب بعد", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              final books = snapshot.data!;
              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildMyBookCard(context, books[index]),
                    childCount: books.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),

      floatingActionButton: _buildModernSpeedDial(context),
    );
  }

  Widget _buildMyBookCard(BuildContext context, UploadPdf book) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: IntrinsicHeight(
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              Container(
                width: 6,
                color: book.isSold ? Colors.red : Colors.green,
              ),

              Padding(
                padding: const EdgeInsets.all(12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: book.coverImageUrl,
                    width: 80, height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(book.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(book.isSold ? "تم البيع" : "معروض حالياً",
                          style: TextStyle(color: book.isSold ? Colors.red : Colors.green, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _buildSmallInfo(Icons.school, book.university),
                          const SizedBox(width: 10),
                          _buildSmallInfo(Icons.attach_money, book.priceType == 'free' ? 'مجاني' : '${book.price} JD'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              _buildManagementMenu(context, book),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallInfo(IconData icon, String text) {
    return Row(
      children: [
        Text(text, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(width: 4),
        Icon(icon, size: 14, color: Colors.grey),
      ],
    );
  }

  Widget _buildManagementMenu(BuildContext context, UploadPdf book) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.grey),
      onSelected: (value) {
        if (value == 'view') {
          Navigator.push(context, MaterialPageRoute(builder: (context) => BookItem(book: book, currentUserId: currentUserId)));
        } else if (value == 'sold') {
          DatabaseService.markAsSold(book.id);
        } else if (value == 'delete') {
          _confirmDelete(context, book.id);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'view', child: ListTile(leading: Icon(Icons.remove_red_eye), title: Text('عرض'))),
        const PopupMenuItem(value: 'sold', child: ListTile(leading: Icon(Icons.check_circle), title: Text('تمييز كمباع'))),
        const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete, color: Colors.red), title: Text('حذف', style: TextStyle(color: Colors.red)))),
      ],
    );
  }

  Widget _buildModernSpeedDial(BuildContext context) {
    return SpeedDial(
      icon: Icons.add,
      activeIcon: Icons.close,
      backgroundColor: Colors.blueAccent,
      foregroundColor: Colors.white,
      overlayColor: Colors.black,
      overlayOpacity: 0.5,
      spacing: 12,
      spaceBetweenChildren: 12,
      children: [
        SpeedDialChild(
          child: const Icon(Icons.menu_book_rounded, color: Colors.white),
          backgroundColor: Colors.orange,
          label: 'إضافة كتاب أو ملف',
          labelStyle: const TextStyle(fontWeight: FontWeight.w500),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AddFile(currentUserId: currentUserId))),
        ),
        SpeedDialChild(
          child: const Icon(Icons.edit_document, color: Colors.white),
          backgroundColor: Colors.green,
          label: 'إضافة منشور جديد',
          labelStyle: const TextStyle(fontWeight: FontWeight.w500),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AddPost(currentUserId: currentUserId))),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, String bookId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("حذف الإعلان", textAlign: TextAlign.right),
        content: const Text("هل أنت متأكد من حذف هذا الكتاب نهائياً؟", textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("إلغاء")),
          TextButton(
            onPressed: () {
              DatabaseService.deleteBook(bookId);
              Navigator.pop(context);
            },
            child: const Text("حذف", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}