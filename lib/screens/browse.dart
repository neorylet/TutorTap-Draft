import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/tutor_profile.dart';
import '../providers/catalog_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/filter_chip_pill.dart';
import '../widgets/tutor_card.dart';
import 'screen_scaffold.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _initialized = false;
  bool _fetchingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final ScrollPosition position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 400) return;
    if (_fetchingMore) return;
    final CatalogProvider catalog = context.read<CatalogProvider>();
    if (!catalog.hasMore || catalog.isLoading) return;
    _fetchingMore = true;
    catalog.loadMore().whenComplete(() {
      if (mounted) _fetchingMore = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<CatalogProvider>().loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final CatalogProvider catalog = context.watch<CatalogProvider>();
    final List<String> subjects = catalog.availableSubjects.take(8).toList();
    final TextTheme text = Theme.of(context).textTheme;
    final int avgRate = catalog.tutors.isEmpty
        ? 0
        : (catalog.tutors.fold<double>(
                  0,
                  (double sum, TutorProfile tutor) => sum + tutor.hourlyRate,
                ) /
                catalog.tutors.length)
            .round();

    return ScreenScaffold(
      title: 'Find a tutor',
      subtitle: catalog.tutors.isEmpty
          ? 'Verified people, clear rates, online sessions.'
          : '${catalog.tutors.length} available this week · avg ₱$avgRate/hr',
      showBack: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: catalog.setSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search name or subject',
              prefixIcon: const Icon(Icons.search_outlined),
              suffixIcon: catalog.searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        catalog.setSearchQuery('');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                for (final String subject in subjects)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChipPill(
                      label: subject,
                      tint: AppColors.subjectTint(subject),
                      selected: catalog.selectedSubjects.contains(subject),
                      onTap: () => catalog.toggleSubject(subject),
                    ),
                  ),
                FilterChipPill(
                  label: 'Available now',
                  icon: Icons.schedule_outlined,
                  selected: catalog.availableOnly,
                  onTap: () =>
                      catalog.setAvailableOnly(!catalog.availableOnly),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  '${catalog.tutors.length} tutor${catalog.tutors.length == 1 ? '' : 's'} match · sorted by rating',
                  style: text.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ),
              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  color: AppColors.inkSoft,
                  icon: Icon(
                    catalog.isGridView
                        ? Icons.list_rounded
                        : Icons.grid_view_rounded,
                  ),
                  onPressed: catalog.toggleViewMode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: catalog.isLoading && catalog.tutors.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : catalog.tutors.isEmpty
                    ? const EmptyHint(
                        icon: Icons.search_off_rounded,
                        title: 'No tutors found',
                        message: 'Try a different subject or clear your filters.',
                      )
                    : catalog.isGridView
                        ? GridView.builder(
                            controller: _scrollController,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: catalog.tutors.length,
                            itemBuilder: (BuildContext context, int index) {
                              final TutorProfile tutor = catalog.tutors[index];
                              return TutorCard(
                                tutor: tutor,
                                grid: true,
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.tutorProfile,
                                  arguments: tutor.uid,
                                ),
                              );
                            },
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            itemCount: catalog.tutors.length,
                            itemBuilder: (BuildContext context, int index) {
                              final TutorProfile tutor = catalog.tutors[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TutorCard(
                                  tutor: tutor,
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.tutorProfile,
                                    arguments: tutor.uid,
                                  ),
                                ),
                              );
                            },
                          ),
          ),
          if (catalog.isLoading && catalog.tutors.isNotEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
