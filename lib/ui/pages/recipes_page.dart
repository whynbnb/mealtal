import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'recipe_detail_page.dart';
import 'recipe_edit_page.dart';
import 'shopping_page.dart';

class RecipesPage extends StatefulWidget {
  RecipesPage({super.key});

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _tag = '全部';
  int _sort = 0;

  static List<String> _sorts = ['最近更新', '评分', '时长'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Recipe> _filter(List<Recipe> source, String tag) {
    final query = _query.trim().toLowerCase();
    final list = source.where((recipe) {
      if (tag != '全部' &&
          !recipe.tags.any(
            (value) => value.trim().toLowerCase() == tag.trim().toLowerCase(),
          )) {
        return false;
      }
      if (query.isEmpty) return true;
      if (recipe.title.toLowerCase().contains(query)) return true;
      if (recipe.summary.toLowerCase().contains(query)) return true;
      if (recipe.tags.any((item) => item.toLowerCase().contains(query))) {
        return true;
      }
      return recipe.ingredients.any(
        (item) => item.name.toLowerCase().contains(query),
      );
    }).toList();

    switch (_sort) {
      case 1:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case 2:
        list.sort(
          (a, b) => (a.minutes == 0 ? 9999 : a.minutes).compareTo(
            b.minutes == 0 ? 9999 : b.minutes,
          ),
        );
    }
    return list;
  }

  void _openEditor() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => RecipeEditPage()));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tags = app.allRecipeTags;
    final activeTag = tags.contains(_tag) ? _tag : '全部';
    final list = _filter(app.recipes, activeTag);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding(context, top: 30, bottom: 0),
              sliver: SliverToBoxAdapter(
                child: PageHeader(
                  kicker: 'RECIPES / 菜谱',
                  title: '菜谱库',
                  subtitle:
                      '共 ${app.recipes.length} 道 · ${app.totalSteps} 个步骤 · '
                      '每份材料与每个步骤都可以配图写说明',
                  actions: [
                    SteelButton(
                      label: '新建菜谱',
                      icon: Icons.add_rounded,
                      onTap: _openEditor,
                    ),
                    SteelButton(
                      label: '购物清单',
                      icon: Icons.shopping_basket_outlined,
                      kind: SteelButtonKind.ghost,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => ShoppingPage()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 22, bottom: 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final searchWidth =
                            constraints.maxWidth < phoneBreakpoint
                            ? constraints.maxWidth
                            : 258.0;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: searchWidth,
                              child: SteelField(
                                controller: _search,
                                hint: '搜索菜名 / 材料 / 标签',
                                dense: true,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                                suffixIcon: Icon(
                                  Icons.search_rounded,
                                  size: 16,
                                  color: Steel.faint,
                                ),
                              ),
                            ),
                            for (var i = 0; i < _sorts.length; i++)
                              SteelChip(
                                label: _sorts[i],
                                dense: true,
                                selected: _sort == i,
                                onTap: () => setState(() => _sort = i),
                              ),
                          ],
                        );
                      },
                    ),
                    if (tags.isNotEmpty) ...[
                      SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SteelChip(
                            label: '全部',
                            dense: true,
                            selected: activeTag == '全部',
                            onTap: () => setState(() => _tag = '全部'),
                          ),
                          for (final tag in tags)
                            SteelChip(
                              label: tag,
                              dense: true,
                              selected: activeTag == tag,
                              onTap: () => setState(() => _tag = tag),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 18, bottom: 52),
              sliver: list.isEmpty
                  ? SliverToBoxAdapter(
                      child: app.recipes.isEmpty
                          ? EmptyState(
                              icon: Icons.menu_book_rounded,
                              title: '菜谱库是空的',
                              hint: '一道菜可以拆成任意多个步骤，每一步都能放图、写说明；材料也一样。',
                              action: SteelButton(
                                label: '写第一道菜',
                                icon: Icons.add_rounded,
                                onTap: _openEditor,
                              ),
                            )
                          : EmptyState(
                              icon: Icons.search_off_rounded,
                              title: '没有匹配的菜谱',
                              hint: '换个关键词，或者把标签切回「全部」。',
                            ),
                    )
                  : SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 340,
                        mainAxisExtent: 250,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final recipe = list[index];
                        return RecipeCard(
                          recipe: recipe,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RecipeDetailPage(recipeId: recipe.id),
                            ),
                          ),
                        );
                      }, childCount: list.length),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
