import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../widgets/bookmark_item_tile.dart';

class BookmarksPage extends StatefulWidget {
  const BookmarksPage({super.key});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  int _selectedTabIndex = 0; // 0: Favorit (Love), 1: Bookmark & Catatan

  late List<SavedVerseItem> _allVerses;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _allVerses = [
      SavedVerseItem(
        id: 'sv-1',
        surahName: 'Al-Baqarah',
        surahNumber: 2,
        verseNumber: 286,
        pageNumber: 49,
        juzNumber: 3,
        arabicText: 'لَا يُكَلِّفُ ٱللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا ٱكْتَسَبَتْ ۗ',
        translationText: 'Allah tidak membebani seseorang melainkan sesuai dengan kesanggupannya. Dia mendapat (pahala) dari (kebajikan) yang dikerjakannya...',
        note:
            'Pengingat utama saat merasa lelah menghadapi tantangan pekerjaan.',
        type: SavedItemType.bookmark,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      SavedVerseItem(
        id: 'sv-2',
        surahName: 'Ar-Ra\'d',
        surahNumber: 13,
        verseNumber: 28,
        pageNumber: 252,
        juzNumber: 13,
        arabicText: 'ٱلَّذِينَ ءَامَنُوا۟ وَتَطْمَئِنُّ قُلُوبُهُم بِذِكْرِ ٱللَّهِ ۗ أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ',
        translationText: '(Yaitu) orang-orang yang beriman dan hati mereka menjadi tenteram dengan mengingat Allah. Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.',
        type: SavedItemType.favorite,
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      SavedVerseItem(
        id: 'sv-3',
        surahName: 'Al-Kahf',
        surahNumber: 18,
        verseNumber: 10,
        pageNumber: 293,
        juzNumber: 15,
        arabicText: 'إِذْ أَوَى ٱلْفِتْيَةُ إِلَى ٱلْكَهْفِ فَقَالُوا۟ رَبَّنَآ ءَاتِنَا مِن لَّدُنكَ رَحْمَةًۭ وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًۭا',
        translationText: '(Ingatlah) ketika pemuda-pemuda itu berlindung ke dalam gua lalu mereka berdoa...',
        type: SavedItemType.favorite,
        createdAt: now.subtract(const Duration(days: 8)),
      ),
      SavedVerseItem(
        id: 'sv-4',
        surahName: 'Ali \'Imran',
        surahNumber: 3,
        verseNumber: 139,
        pageNumber: 67,
        juzNumber: 4,
        arabicText: 'وَلَا تَهِنُوا۟ وَلَا تَحْزَنُوا۟ وَأَنتُمُ ٱلْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ',
        translationText: 'Dan janganlah kamu (merasa) lemah, dan janganlah (pula) bersedih hati, sebab kamu paling tinggi (derajatnya), jika kamu orang yang beriman.',
        note: 'Penenang hati dan penyemangat tekad berjuang.',
        type: SavedItemType.bookmark,
        createdAt: now.subtract(const Duration(days: 14)),
      ),
    ];
  }

  void _deleteItem(String id) {
    setState(() {
      _allVerses.removeWhere((item) => item.id == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ayat berhasil dihapus dari simpanan.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _editNote(SavedVerseItem item) {
    final controller = TextEditingController(text: item.note ?? '');
    final colors = context.colors;
    final typography = context.typography;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) => Padding(
        padding: EdgeInsets.only(
          left: QurafySpacing.space4,
          right: QurafySpacing.space4,
          top: QurafySpacing.space4,
          bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Catatan Tadabbur',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 16.0,
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.x, size: 18, color: colors.muted),
                  onPressed: () => Navigator.pop(bottomSheetContext),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'QS. ${item.surahName} : ${item.verseNumber}',
              style: typography.caption.copyWith(color: colors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Tuliskan catatan tadabbur atau refleksi pribadi...',
                hintStyle: typography.caption.copyWith(color: colors.faint),
                filled: true,
                fillColor: colors.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.edgeSoft),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.edgeSoft),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.accent),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  final newNote = controller.text.trim();
                  setState(() {
                    final index = _allVerses.indexWhere((e) => e.id == item.id);
                    if (index != -1) {
                      _allVerses[index] = SavedVerseItem(
                        id: item.id,
                        surahName: item.surahName,
                        surahNumber: item.surahNumber,
                        verseNumber: item.verseNumber,
                        pageNumber: item.pageNumber,
                        juzNumber: item.juzNumber,
                        arabicText: item.arabicText,
                        translationText: item.translationText,
                        note: newNote.isNotEmpty ? newNote : null,
                        type: item.type,
                        createdAt: item.createdAt,
                      );
                    }
                  });
                  Navigator.pop(bottomSheetContext);
                },
                child: const Text(
                  'Simpan Catatan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openReader(SavedVerseItem item) {
    context.push(
      '${AppRouter.quranReaderPath}?chapter=${item.surahNumber}&surahName=${Uri.encodeComponent(item.surahName)}&initialVerse=${item.verseNumber}',
    );
  }

  List<SavedVerseItem> get _filteredList {
    if (_selectedTabIndex == 0) {
      return _allVerses
          .where((item) => item.type == SavedItemType.favorite)
          .toList();
    }
    return _allVerses
        .where((item) => item.type == SavedItemType.bookmark)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final filtered = _filteredList;

    final favoriteCount = _allVerses
        .where((e) => e.type == SavedItemType.favorite)
        .length;
    final bookmarkCount = _allVerses
        .where((e) => e.type == SavedItemType.bookmark)
        .length;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Simpanan Ayat',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: Column(
        children: [
          // Top 2-Segment Tab (Favorit Love & Bookmark Notes)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: 8.0,
            ),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1.0),
              ),
              child: Row(
                children: [
                  _buildTab(
                    icon: LucideIcons.heart,
                    label: 'Favorit ($favoriteCount)',
                    index: 0,
                    colors: colors,
                    typography: typography,
                  ),
                  _buildTab(
                    icon: LucideIcons.bookmarkCheck,
                    label: 'Bookmark ($bookmarkCount)',
                    index: 1,
                    colors: colors,
                    typography: typography,
                  ),
                ],
              ),
            ),
          ),
          Divider(color: colors.edgeSoft, height: 1.0),

          // Items List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _selectedTabIndex == 0
                                  ? LucideIcons.heart
                                  : LucideIcons.bookmark,
                              size: 22,
                              color: colors.faint,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _selectedTabIndex == 0
                                ? 'Belum ada ayat favorit'
                                : 'Belum ada bookmark ayat',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 15.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedTabIndex == 0
                                ? 'Ketuk ikon love pada ayat di pembaca Al-Qur\'an untuk menandai ayat favorit Anda.'
                                : 'Tandai ayat dengan bookmark dan tambahkan catatan tadabbur pribadi.',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 12.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(QurafySpacing.space4),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: BookmarkItemTile(
                          item: item,
                          onTap: () => _openReader(item),
                          onDelete: () => _deleteItem(item.id),
                          onEditNote: _selectedTabIndex == 1
                              ? () => _editNote(item)
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required IconData icon,
    required String label,
    required int index,
    required dynamic colors,
    required dynamic typography,
  }) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? colors.paper : colors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: typography.caption.copyWith(
                  color: isSelected ? colors.paper : colors.muted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
