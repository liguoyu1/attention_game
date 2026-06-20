/// 里程碑数据 — 连续训练天数对应的成就徽章
class MilestoneData {
  final int days;
  final String emoji;
  final String title;
  final String subtitle;
  final int color;

  const MilestoneData({
    required this.days,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  factory MilestoneData.fromJson(Map<String, dynamic> json) {
    final hex = (json['color'] as String?) ?? '#000000';
    return MilestoneData(
      days: (json['days'] as num?)?.toInt() ?? 0,
      emoji: (json['emoji'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      color: int.parse(hex.replaceFirst('#', '0xFF')),
    );
  }

  static const List<MilestoneData> defaults = [
    MilestoneData(days: 3, emoji: '🌱', title: '初露锋芒', subtitle: '已连续 3 天训练，习惯正在养成！', color: 0xFF10B981),
    MilestoneData(days: 7, emoji: '🔥', title: '一周达人', subtitle: '坚持一周了，你的大脑正在变强！', color: 0xFFF59E0B),
    MilestoneData(days: 14, emoji: '⚡', title: '两周战士', subtitle: '连续两周！自律让你与众不同', color: 0xFF8B5CF6),
    MilestoneData(days: 30, emoji: '🏆', title: '月度冠军', subtitle: '整整一个月！你已经超越 90% 的人', color: 0xFFEF4444),
    MilestoneData(days: 60, emoji: '💎', title: '钻石毅力', subtitle: '两个月不间断，钢铁般的意志力', color: 0xFF3B82F6),
    MilestoneData(days: 100, emoji: '👑', title: '百天王者', subtitle: '100 天！这是传奇级别的坚持', color: 0xFFD97706),
    MilestoneData(days: 200, emoji: '🌟', title: '璀璨星辰', subtitle: '200 天如一日，你已经不是普通人了', color: 0xFF6366F1),
    MilestoneData(days: 365, emoji: '🎯', title: '年度传说', subtitle: '一整年！你的名字将被永远铭记', color: 0xFF059669),
  ];

  static MilestoneData? hit(int streakDays, List<MilestoneData> milestones) {
    for (final m in milestones) {
      if (m.days == streakDays) return m;
    }
    return null;
  }
}
