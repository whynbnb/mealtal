/// 带数字、金额、名称的界面文案模板。
///
/// 这些文案在运行时才拼出来，无法用精确字典命中；这里用锚定正则只转换
/// 结构明确的界面句式，避免误伤用户自己写的菜名、备注和标签。
final List<(RegExp, String)> _enTemplates = [
  // 日期 / 月份
  (RegExp(r'^(\d+) 年 (\d+) 月$'), '{1}-{2}'),
  (RegExp(r'^(\d+) 月$'), 'Month {1}'),

  // 预算
  (RegExp(r'^当前月预算 (.+)$'), 'This month budget {1}'),
  (RegExp(r'^(\d+) 月预算 (.+)$'), 'Month {1} budget {2}'),
  (RegExp(r'^还没设置当前月预算。$'), 'No budget set for this month.'),
  (RegExp(r'^还没设置(\d+) 月预算。$'), 'No budget set for month {1}.'),
  (RegExp(
    r'^当前月已用 (\d+)% · (\d+) 顿 · 均 (.+)$',
  ), 'This month used {1}% · {2} meals · avg {3}'),
  (RegExp(
    r'^(\d+) 月已用 (\d+)% · (\d+) 顿 · 均 (.+)$',
  ), 'Month {1} used {2}% · {3} meals · avg {4}'),
  (RegExp(r'^剩余 (.+)$'), 'Left {1}'),
  (RegExp(r'^超出 (.+)$'), 'Over {1}'),

  // 页面副标题 / 概览
  (RegExp(
    r'^共 (\d+) 顿 · 累计 (.+) · 数据全部来自本机记录$',
  ), '{1} meals · total {2} · all data stays on this device'),
  (RegExp(
    r'^共 (\d+) 顿 · 累计 (.+) · 本月 (.+)$',
  ), '{1} meals · total {2} · this month {3}'),
  (RegExp(
    r'^共 (\d+) 道 · (\d+) 个步骤 · 每份材料与每个步骤都可以配图写说明$',
  ), '{1} recipes · {2} steps · every ingredient and step can have photos and notes'),
  (RegExp(
    r'^共 (\d+) 家 · 营业 (\d+) · 歇业 (\d+) · 外卖 (\d+) · 堂食 (\d+)$',
  ), '{1} places · open {2} · closed {3} · delivery {4} · dine-in {5}'),
  (RegExp(
    r'^共 (\d+) 个品牌 · 覆盖 (\d+) 家店铺 · 共享一份菜单，各店只覆盖差异价格$',
  ), '{1} brands · covering {2} places · shared menu with per-shop price overrides'),
  (RegExp(
    r'^菜谱 (\d+) 道 · 品牌 (\d+) 个 · 店铺 (\d+) 家 · 用餐 (\d+) 顿$',
  ), 'Recipes {1} · Brands {2} · Places {3} · Meals {4}'),
  (RegExp(r'^营业 (\d+) · 歇业 (\d+)$'), 'Open {1} · Closed {2}'),
  (RegExp(r'^营业 (\d+) 家$'), 'Open {1} shops'),
  (RegExp(r'^累计 (.+)$'), 'Total {1}'),
  (RegExp(r'^最近：(.+)$'), 'Latest: {1}'),
  (RegExp(r'^平均评分 (.+)$'), 'Average rating {1}'),
  (RegExp(r'^本月 (.+)$'), 'This month {1}'),
  (RegExp(r'^(\d+) 顿 · 均分 (.+)$'), '{1} meals · avg {2}'),
  (RegExp(r'^(\d+) 顿 · 均 (.+)$'), '{1} meals · avg {2}'),
  (RegExp(r'^(.+) · (\d+) 顿 · 均 (.+)$'), '{1} · {2} meals · avg {3}'),

  // 组合计数
  (RegExp(r'^(\d+) 道在售 · 吃过 (\d+) 顿$'), '{1} on menu · {2} meals eaten'),
  (RegExp(r'^(\d+) 家店 · (\d+) 道共享菜$'), '{1} shops · {2} shared dishes'),
  (RegExp(r'^(\d+) 种材料 · (\d+) 个步骤$'), '{1} ingredients · {2} steps'),
  (RegExp(r'^(\d+) 份 · (.+) · (.+)$'), '{1} servings · {2} · {3}'),
  (RegExp(r'^(\d+) 份 · (.+)$'), '{1} servings · {2}'),
  (RegExp(r'^(\d+) 顿 · (.+)$'), '{1} meals · {2}'),
  (RegExp(r'^(.+) · (\d+) 顿$'), '{1} · {2} meals'),
  (RegExp(r'^(.+) · (\d+) 家$'), '{1} · {2} shops'),
  (RegExp(r'^(.+) · (\d+) 条$'), '{1} · {2} items'),
  (RegExp(r'^(.+) · (\d+) 份$'), '{1} · {2} servings'),
  (RegExp(r'^(.+) · (\d+) 道菜$'), '{1} · {2} dishes'),

  // 单位
  (RegExp(r'^(\d+) 分钟 · 计时$'), '{1} min · Timer'),
  (RegExp(r'^(\d+) 分钟 · 开计时$'), '{1} min · Start timer'),
  (RegExp(r'^(\d+) 分钟$'), '{1} min'),
  (RegExp(r'^(\d+) 人份$'), '{1} servings'),
  (RegExp(r'^(\d+) 个步骤$'), '{1} steps'),
  (RegExp(r'^(\d+) 种材料$'), '{1} ingredients'),
  (RegExp(r'^(\d+) 道共享菜$'), '{1} shared dishes'),
  (RegExp(r'^(\d+) 道菜$'), '{1} dishes'),
  (RegExp(r'^(\d+) 顿$'), '{1} meals'),
  (RegExp(r'^(\d+) 道$'), '{1} dishes'),
  (RegExp(r'^(\d+) 家门店$'), '{1} shops'),
  (RegExp(r'^(\d+) 家店$'), '{1} shops'),
  (RegExp(r'^(\d+) 家$'), '{1} shops'),
  (RegExp(r'^(\d+) 个品牌$'), '{1} brands'),
  (RegExp(r'^(\d+) 个入口$'), '{1} tabs'),
  (RegExp(r'^(\d+) 条$'), '{1} items'),
  (RegExp(r'^(\d+) 项$'), '{1} items'),
  (RegExp(r'^(\d+) 份$'), '{1} servings'),
  (RegExp(r'^(\d+) 人$'), '{1} people'),
  (RegExp(r'^(\d+) 人 · 人均 (.+)$'), '{1} people · {2}/person'),
  (RegExp(r'^优惠 (.+)$'), 'Discount {1}'),
  (RegExp(r'^(\d+) 天内不重复$'), 'No repeat within {1} days'),

  // 导航 / 列表 / 媒体
  (RegExp(r'^全部 (\d+)$'), 'All {1}'),
  (RegExp(r'^已引用 (\d+)$'), 'Referenced {1}'),
  (RegExp(r'^孤儿 (\d+)$'), 'Orphans {1}'),
  (RegExp(
    r'^共 (\d+) 张图片，(\d+) 个文件仍被记录引用，发现 (\d+) 张孤儿图片，占用 (.+)。媒体目录总大小 (.+)。$',
  ), '{1} images; {2} still referenced; {3} orphan images using {4}. Media folder total {5}.'),
  (RegExp(
    r'^会永久删除 (\d+) 张没有记录引用的图片，回收站里可恢复的记录已经排除。$',
  ), 'Permanently delete {1} unreferenced images. Restorable trash entries are excluded.'),
  (RegExp(r'^已清理 (\d+) 张图片$'), 'Removed {1} images'),
  (RegExp(r'^图片目录：(.+)$'), 'Image folder: {1}'),
  (RegExp(r'^当前 (\d+) 条 · 保留上限 (.+)$'), 'Now {1} items · retention {2}'),
  (RegExp(r'^回收站里有 (\d+) 条记录。删除的菜谱、品牌、店铺和用餐都能从这里恢复。$'),
      'Trash has {1} records. Deleted recipes, brands, shops and meals can be restored here.'),

  // 合并 / 相似度
  (RegExp(r'^已合并 (\d+) 条重复记录$'), 'Merged {1} duplicate records'),
  (RegExp(r'^共 (\d+) 组。每组都会先留一份快照到回收站。$'),
      '{1} groups. A snapshot is saved to Trash for each.'),
  (RegExp(r'^相似度 (\d+)%$'), 'Similarity {1}%'),

  // 步骤 / 进度
  (RegExp(r'^步骤 (\d+) / (\d+)$'), 'Step {1} / {2}'),
  (RegExp(r'^步骤 (\d+)$'), 'Step {1}'),
  (RegExp(r'^(\d+) / (\d+) 完成$'), '{1} / {2} done'),
  (RegExp(r'^已选 (\d+) 道$'), '{1} dishes selected'),

  // 随机
  (RegExp(r'^标签 (.+)$'), 'Tags {1}'),
  (RegExp(r'^预算 (.+)$'), 'Budget {1}'),
  (RegExp(r'^(.+) 里还没有可摇的内容，先去添加菜谱或店铺$'),
      'No candidates in {1}. Add recipes or places first.'),
  (RegExp(r'^(.+) 里没有符合 (.+) 的候选，放宽一点试试$'),
      'No candidates in {1} for {2}. Loosen the filters.'),
  (RegExp(r'^上次摇到了 (.+)，再摇一次会重新随机方式$'),
      'Last pick: {1}. Roll again to randomize mode.'),
  (RegExp(r'^命中任一标签即可 · 已选 (.+)$'), 'Any matching tag · selected {1}'),
  (RegExp(r'^摇一次 · (.+)$'), 'Roll once · {1}'),
  (RegExp(r'^正在摇 · (.+)$'), 'Rolling · {1}'),
  (RegExp(r'^预计花费 (.+)$'), 'Estimated {1}'),
  (RegExp(r'^今天就吃这家 · (.+)$'), 'This one today · {1}'),
  (RegExp(r'^按店铺价格设定估算 · (.+)$'), 'Estimated from shop price · {1}'),
  (RegExp(r'^目标 (.+) · 这道菜没设价格，不计入预算$'),
      'Target {1} · no price set, excluded from budget'),
  (RegExp(r'^目标 (.+) · 这份要 (.+)，超了 (.+)$'),
      'Target {1} · costs {2}, over by {3}'),
  (RegExp(r'^目标 (.+) · 还差 (.+)$'), 'Target {1} · {2} short'),
  (RegExp(r'^命中 (.+)$'), 'Matched {1}'),

  // 备份 / 错误提示
  (RegExp(r'^已保存到 (.+)$'), 'Saved to {1}'),
  (RegExp(r'^保存失败：(.+)$'), 'Save failed: {1}'),
  (RegExp(r'^选图失败：(.+)$'), 'Image pick failed: {1}'),
  (RegExp(r'^导出失败：(.+)$'), 'Export failed: {1}'),
  (RegExp(r'^导入失败：(.+)$'), 'Import failed: {1}'),
  (RegExp(r'^已加入 (\d+) 项材料$'), 'Added {1} ingredients'),
  (RegExp(r'^还剩 (\d+) 项没买。$'), '{1} items left to buy.'),

  // 详情页 / 删除确认
  (RegExp(r'^来自 (\d+) 顿历史$'), 'From {1} past meals'),
  (RegExp(r'^品牌共享菜单 · (.+)$'), 'Brand menu · {1}'),
  (RegExp(r'^创建于 (.+) · 更新于 (.+)$'), 'Created {1} · Updated {2}'),
  (RegExp(r'^含歇业 \((\d+)\)$'), 'Include closed ({1})'),
  (RegExp(r'^「(.+)」会从回收站移除。$'), '「{1}」 will be removed from Trash.'),
  (RegExp(
    r'^「(.+)」的菜单、照片和用餐记录都会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), '「{1}」 dishes, photos and meal records will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的材料、步骤和图片记录都会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), '「{1}」 ingredients, steps and photos will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的菜单和照片都会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), '「{1}」 dishes and photos will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的菜单、照片，以及关联的 (\d+) 条用餐记录都会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), '「{1}」 dishes, photos and {2} related meals will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的这顿饭会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), 'This meal at 「{1}」 will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的共享菜单会被移除，会先放进回收站，可从设置里的回收站恢复。$',
  ), '「{1}」 shared menu will be removed. A snapshot goes to Trash first and can be restored from Settings.'),
  (RegExp(
    r'^「(.+)」的共享菜单会被移除。旗下 (\d+) 家店铺会变成独立店铺，共享菜单会按各店当前价格复制成自己的菜单，店铺特有菜品保留。$',
  ), '「{1}」 shared menu will be removed. {2} shops become standalone; the shared menu is copied at current prices and shop-only dishes stay.'),
];

String? enTemplate(String text) {
  for (final (pattern, replacement) in _enTemplates) {
    final match = pattern.firstMatch(text);
    if (match == null) continue;
    var result = replacement;
    for (var i = match.groupCount; i >= 1; i--) {
      result = result.replaceAll('{$i}', match.group(i) ?? '');
    }
    return result;
  }
  return null;
}
