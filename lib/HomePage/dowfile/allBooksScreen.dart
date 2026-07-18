import 'package:campushub/HomePage/dowfile/details_book.dart';
import 'package:campushub/core/theme/app_colors.dart';
import 'package:campushub/core/theme/app_spacing.dart';
import 'package:campushub/core/widgets/book_marketplace_card.dart';
import 'package:campushub/service/DatabaseService.dart';
import 'package:campushub/service/model/UploadPdf.dart';
import 'package:flutter/material.dart';

class AllBooksScreen extends StatefulWidget {
  final String currentUserId;
  const AllBooksScreen({super.key, required this.currentUserId});

  @override
  State<AllBooksScreen> createState() => _AllBooksScreenState();
}

class _AllBooksScreenState extends State<AllBooksScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedUniversity = 'الكل';
  String _selectedPriceType = 'الكل';
  String _selectedCondition = 'الكل';

  final List<String> universities = [
    'الكل',
    'الجامعة الأردنية',
    'جامعة اليرموك',
    'جامعة مؤتة',
    'العلوم والتكنولوجيا',
    'الجامعة الهاشمية',
    'جامعة آل البيت',
    'جامعة البلقاء التطبيقية',
    'جامعة الحسين بن طلال',
    'جامعة الطفيلة التقنية',
    'الجامعة الألمانية',
    'جامعة عمان الأهلية',
  ];
  final List<String> priceTypes = ['الكل', 'Free', 'Paid'];
  final List<String> conditions = [
    'الكل',
    'جديد',
    'مستعمل - ممتاز',
    'مستعمل - جيد',
    'مستعمل - مقبول',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterPicker(String type) {
    late List<String> currentList;
    late String currentSelected;

    if (type == 'الجامعة') {
      currentList = universities;
      currentSelected = _selectedUniversity;
    } else if (type == 'السعر') {
      currentList = priceTypes;
      currentSelected = _selectedPriceType;
    } else {
      currentList = conditions;
      currentSelected = _selectedCondition;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'اختر $type',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: currentList.length,
                    itemBuilder: (context, index) {
                      final value = currentList[index];
                      final isSelected = currentSelected == value;
                      return ListTile(
                        title: Text(
                          value,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle,
                                color: AppColors.primary)
                            : null,
                        onTap: () {
                          setState(() {
                            if (type == 'الجامعة') {
                              _selectedUniversity = value;
                            } else if (type == 'السعر') {
                              _selectedPriceType = value;
                            } else {
                              _selectedCondition = value;
                            }
                          });
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<UploadPdf> _filterBooks(List<UploadPdf> books) {
    return books.where((book) {
      final matchesSearch =
          book.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesUniversity = _selectedUniversity == 'الكل' ||
          book.university == _selectedUniversity;
      final matchesPriceType = _selectedPriceType == 'الكل' ||
          book.priceType == _selectedPriceType.toLowerCase();
      final matchesCondition = _selectedCondition == 'الكل' ||
          book.condition == _selectedCondition;
      return matchesSearch &&
          matchesUniversity &&
          matchesPriceType &&
          matchesCondition;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            elevation: 0,
            backgroundColor: AppColors.primary,
            expandedHeight: 112,
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: false,
              titlePadding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                bottom: AppSpacing.md,
              ),
              title: const Text(
                'Book Marketplace',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      right: AppSpacing.lg,
                      bottom: 48,
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 56,
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _buildSearchAndFilters()),
          StreamBuilder<List<UploadPdf>>(
            stream: DatabaseService.getAllBooksStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const SliverFillRemaining(child: _EmptyState());
              }

              final filteredBooks = _filterBooks(snapshot.data!);

              if (filteredBooks.isEmpty) {
                return const SliverFillRemaining(child: _EmptyState());
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xxxl,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    childAspectRatio: 0.58,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final book = filteredBooks[index];
                      return BookMarketplaceCard(
                        book: book,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BookItem(
                              book: book,
                              currentUserId: widget.currentUserId,
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: filteredBooks.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  hintText: 'Search books, PDFs, courses…',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.primary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  children: [
                    _buildFilterChip('الجامعة', _selectedUniversity),
                    const SizedBox(width: AppSpacing.sm),
                    _buildFilterChip('السعر', _selectedPriceType),
                    const SizedBox(width: AppSpacing.sm),
                    _buildFilterChip('الحالة', _selectedCondition),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String currentVal) {
    final isDefault = currentVal == 'الكل';
    return FilterChip(
      label: Text(
        '$label: $currentVal',
        style: TextStyle(
          fontSize: 12,
          color: isDefault ? AppColors.textSecondary : AppColors.primary,
        ),
      ),
      selected: !isDefault,
      onSelected: (_) => _showFilterPicker(label),
      backgroundColor: AppColors.surfaceVariant,
      selectedColor: AppColors.primaryLight,
      checkmarkColor: AppColors.primary,
      side: BorderSide(
        color: isDefault ? AppColors.border : AppColors.primary.withValues(alpha: 0.3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.search_off_rounded, size: 64, color: AppColors.textMuted),
        const SizedBox(height: AppSpacing.md),
        Text(
          'No books found',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Try adjusting your filters',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
