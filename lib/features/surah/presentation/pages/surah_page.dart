import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

class SurahPage extends StatefulWidget {
  const SurahPage({super.key});

  @override
  State<SurahPage> createState() => SurahPageState();
}

class SurahPageState extends State<SurahPage> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  List<SurahModel> get _filteredSurahs {
    if (_searchQuery.isEmpty) return quranSurahs;
    return quranSurahs.where((surah) {
      final query = _searchQuery.toLowerCase();
      return surah.name.toLowerCase().contains(query) ||
          surah.translation.toLowerCase().contains(query) ||
          surah.number.toString().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Surah Al-Qur\'an',
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
            ),
            Text(
              'Telusuri surah untuk mulai tadabbur',
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Input
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari surah...',
                hintStyle: typography.body.copyWith(color: colors.faint),
                prefixIcon: Icon(
                  LucideIcons.search,
                  color: colors.faint,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          LucideIcons.x,
                          color: colors.muted,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.edgeSoft, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colors.accent, width: 1.5),
                ),
              ),
              style: typography.body.copyWith(color: colors.ink),
            ),
          ),

          // Surah List
          Expanded(
            child: _filteredSurahs.isEmpty
                ? Center(
                    child: Text(
                      'Surah tidak ditemukan',
                      style: typography.body.copyWith(color: colors.muted),
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredSurahs.length,
                    itemBuilder: (context, index) {
                      final surah = _filteredSurahs[index];
                      return InkWell(
                        onTap: () {
                          context.push(
                            '${AppRouter.readerPath}?surah=${Uri.encodeComponent(surah.name)}',
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space4,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: colors.edgeSoft,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Number
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: colors.edgeSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    '${surah.number}',
                                    style: typography.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.body,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      surah.name,
                                      style: typography.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${surah.translation} • ${surah.totalVerses} Ayat • ${surah.revelation}',
                                      style: typography.caption.copyWith(
                                        color: colors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Arabic name
                              Text(
                                surah.arabicName,
                                style: typography.arabic.copyWith(
                                  color: colors.accent,
                                  fontSize: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
