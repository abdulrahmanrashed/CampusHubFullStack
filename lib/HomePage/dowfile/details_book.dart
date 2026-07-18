import 'package:cached_network_image/cached_network_image.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class BookItem extends StatelessWidget {
  final UploadPdf book;
  final String currentUserId;

  const BookItem({super.key, required this.book, required this.currentUserId});

  void _launchURL(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  void _downloadFile(String? downloadUrl) async {
    if (downloadUrl == null || downloadUrl.isEmpty) return;

    final status = await Permission.storage.request();
    if (status.isGranted) {
      final taskId = await FlutterDownloader.enqueue(
        url: downloadUrl,
        savedDir: '/storage/emulated/0/Download',
        showNotification: true,
        openFileFromNotification: true,
        saveInPublicStorage: true,
      );
      print("Download started: $taskId");
    } else {
      openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isOwner = currentUserId == book.authorId;
    bool isPdf = book.contactNumber.isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: MediaQuery.of(context).size.height * 0.45,
            pinned: true,
            backgroundColor: Colors.blueAccent,
            actions: [
              if (isOwner)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.black26,
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (value) {
                        if (value == 'sold') DatabaseService.markAsSold(book.id);
                        if (value == 'delete') {
                          DatabaseService.deleteBook(book.id);
                          Navigator.pop(context);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'sold', child: Text('تم البيع/التبرع')),
                        PopupMenuItem(value: 'delete', child: Text('حذف الإعلان', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ),
                ),
            ],
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black26,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: book.id,
                child: CachedNetworkImage(
                  imageUrl: book.coverImageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: Colors.blue[50],
                    child: const Icon(Icons.book, size: 100, color: Colors.blueAccent),
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatusChip(book.isSold),
                      _buildPriceTag(book.priceType),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Text(
                    book.title,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(book.university, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                      const SizedBox(width: 8),
                      const Icon(Icons.location_on, color: Colors.blueAccent, size: 20),
                    ],
                  ),

                  const Divider(height: 40, thickness: 1),

                  const Text("تفاصيل إضافية", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  _buildDetailRow("الحالة", book.condition, Icons.star_outline),
                  _buildDetailRow("الموقع", book.location.isEmpty ? "PDF (رقمي)" : book.location, Icons.place_outlined),
                  _buildDetailRow("السعر",
                      (book.price != null && book.price != 0) ? "${book.price!.toStringAsFixed(2)} JD" : "0.00 JD",
                      Icons.price_change_outlined),

                  const SizedBox(height: 30),

                  const Text("الوصف", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                    book.description,
                    textAlign: TextAlign.right,
                    style: TextStyle(color: Colors.grey[700], fontSize: 15, height: 1.6),
                  ),

                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomActions(isPdf),
    );
  }

  Widget _buildStatusChip(bool isSold) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSold ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isSold ? Colors.red : Colors.green),
      ),
      child: Text(
        isSold ? "مباع" : "متوفر",
        style: TextStyle(color: isSold ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Widget _buildPriceTag(String priceType) {
    bool isFree = priceType.toLowerCase() == 'free';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isFree ? Colors.green : Colors.blueAccent,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        isFree ? "مجاني" : "مدفوع",
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Icon(icon, color: Colors.blueAccent, size: 22),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value, style: TextStyle(color: Colors.grey[700], fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildBottomActions(bool isPdf) {
    if (book.isSold && !isPdf) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        color: Colors.grey[100],
        child: const Text("هذا الكتاب لم يعد متوفراً (تم البيع)",
            textAlign: TextAlign.center, style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: isPdf
          ? ElevatedButton.icon(
        onPressed: () => _downloadFile(book.pdfUrl),
        icon: const Icon(Icons.download_for_offline),
        label: const Text("تحميل ملف الـ PDF", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      )
          : Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _launchURL("https://wa.me/${book.contactNumber}"),
              icon: const Icon(Icons.chat),
              label: const Text("واتساب"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _launchURL("tel:${book.contactNumber}"),
              icon: const Icon(Icons.phone),
              label: const Text("اتصال"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}