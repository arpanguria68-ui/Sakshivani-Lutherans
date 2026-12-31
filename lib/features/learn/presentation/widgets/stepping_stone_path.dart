import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/tactile_button.dart';
import '../../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../../data/companion_repository.dart';
import 'duolingo_learn_assets.dart';

/// Duolingo-inspired full-bleed 3D Learning Path built around Sakshi Vani's
/// warm terracotta, amber, sanctuary blue, plum, cream, and espresso palette
/// and backed by our OpenRive `.riv` animation suite:
/// - Diagonal-ribbon tactile Unit Banners with a separate 3D Guidebook button
/// - 4 chunky 3D isometric coin pucks (`DuolingoLessonPuck`) per unit in a
///   rhythmic S-curve (no thin stick lines, twinkling `✦` sparkles on completed
///   stones, floating pointer `"Start"` / `"शुरू करें"` badge on the active stone)
/// - Mid-unit 3D Illustrated Treasure Chest (`DuolingoTreasureChest3D`, `+35`
///   Sparks) paired opposite the Awassi Lamb on a 3D elliptical stone pedestal
///   (`DuolingoMascotPedestal`)
/// - Unit Finale 3D Crowned Gemstone Trophy Chalice (`DuolingoUnitTrophyChalice`)
/// - Inline Duolingo speech-callout popovers (`DuolingoCalloutPopover`) with
///   upward pointer triangles (`▲`) aimed directly at any tapped node
class SteppingStonePath extends StatefulWidget {
  const SteppingStonePath({
    super.key,
    required this.state,
    required this.isHi,
    required this.selectedNodeId,
    required this.onSelectNode,
    this.onClaimUnitChest,
    this.onOpenStudyPlans,
    this.activeUnitKey,
  });

  final CompanionState state;
  final bool isHi;
  final String? selectedNodeId;
  final ValueChanged<LearningPathNode> onSelectNode;
  final Future<void> Function(int unit)? onClaimUnitChest;
  final VoidCallback? onOpenStudyPlans;
  final GlobalKey? activeUnitKey;

  @override
  State<SteppingStonePath> createState() => _SteppingStonePathState();
}

class _SteppingStonePathState extends State<SteppingStonePath>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  /// Currently expanded Duolingo speech-callout key:
  /// - `'node:<id>'`
  /// - `'chest:<unit>'`
  /// - `'trophy:<unit>'`
  String? _openCalloutKey;

  /// Transient unit-specific mascot cheer override when tapped on its pedestal.
  final Map<int, SheepMood> _pedestalMoodOverrides = <int, SheepMood>{};

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced && _ambientCtrl.isAnimating) {
      _ambientCtrl.stop();
    } else if (!reduced && !_ambientCtrl.isAnimating) {
      _ambientCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  void _toggleCallout(String key) {
    setState(() {
      _openCalloutKey = (_openCalloutKey == key) ? null : key;
    });
  }

  (
    String title,
    String label,
    String description,
    Color bg,
    Color lip,
    SheepMood defaultMascotMood,
  ) _unitMeta(int unit, bool isHi) {
    switch (unit) {
      case 1:
        return (
          isHi ? 'शांति के भजन' : 'Psalms of Peace',
          isHi ? 'इकाई 1' : 'Unit 1',
          isHi
              ? 'शांत दैनिक भजन और बोलकर पढ़ने का अभ्यास'
              : 'Calm daily Psalms & read-aloud practice',
          const Color(0xFF93452B),
          const Color(0xFF6B2E1B),
          SheepMood.wave,
        );
      case 2:
        return (
          isHi ? 'छोटी धर्मशिक्षा' : 'Small Catechism',
          isHi ? 'इकाई 2' : 'Unit 2',
          isHi
              ? 'दस आज्ञाएँ, विश्वास दर्पण और बपतिस्मा'
              : 'Commandments, Apostles’ Creed & Baptism',
          const Color(0xFF4A6FA5),
          const Color(0xFF33507B),
          SheepMood.happy,
        );
      case 3:
        return (
          isHi ? 'साक्षी वाणी गीत' : 'Sakshi Vani Hymns',
          isHi ? 'इकाई 3' : 'Unit 3',
          isHi
              ? 'स्तुति भजन और आराधना स्वर अभ्यास'
              : 'Congregational praise & morning hymns',
          const Color(0xFFC17D3C),
          const Color(0xFF8C5523),
          SheepMood.sing,
        );
      default:
        return (
          isHi ? 'दुरंग पुथी और प्रार्थना' : 'Durang Puthi & Prayer',
          isHi ? 'इकाई 4' : 'Unit 4',
          isHi
              ? 'मुंडारी संगति गीत और प्रभु की प्रार्थना'
              : 'Mundari fellowship hymns & the Lord’s Prayer',
          const Color(0xFF76546A),
          const Color(0xFF53394A),
          SheepMood.pray,
        );
    }
  }

  IconData _nodeIcon(LearningPathNode node) {
    switch (node.category) {
      case 'song':
        return Icons.music_note_rounded;
      case 'prayer':
        return Icons.volunteer_activism_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }

  Widget _buildNodePuckRow({
    required LearningPathNode node,
    required double dx,
    required Color unitColor,
    required Color unitLip,
    required String activeId,
    required double phase,
    required Color ink,
    required Color muted,
  }) {
    final bool completed = widget.state.completedNodeIds.contains(node.id);
    final bool unlocked = widget.state.isNodeUnlocked(node.id);
    final bool isActive = node.id == activeId && !completed;
    final String calloutKey = 'node:${node.id}';
    final bool selected = _openCalloutKey == calloutKey;
    final bool isHi = widget.isHi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: Offset(dx, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DuolingoLessonPuck(
                      icon: _nodeIcon(node),
                      unitColor: completed ? const Color(0xFFC17D3C) : unitColor,
                      unitLipColor: completed
                          ? const Color(0xFF8C5523)
                          : unitLip,
                      completed: completed,
                      unlocked: unlocked,
                      isActive: isActive,
                      selected: selected,
                      ambientPhase: phase,
                      startLabel: isHi ? 'शुरू करें' : 'Start',
                      onTapStartBadge: () {
                        setState(() => _openCalloutKey = null);
                        widget.onSelectNode(node);
                      },
                      onTap: () => _toggleCallout(calloutKey),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 148,
                      child: Text(
                        isHi ? node.titleHi : node.title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: unlocked ? ink : muted.withValues(alpha: 0.56),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (selected)
          DuolingoCalloutPopover(
            title: isHi ? node.titleHi : node.title,
            subtitle: unlocked
                ? '${node.reference} · "${node.text}"'
                : (isHi
                    ? 'अनलॉक करने के लिए पिछला पड़ाव पूरा करें'
                    : 'Complete all levels above to unlock this!'),
            ctaLabel: !unlocked
                ? (isHi ? 'लॉक है' : 'Locked')
                : (completed
                    ? (isHi ? 'फिर अभ्यास करें +15 ज्योति' : 'Practice +15 Jyoti')
                    : (isHi ? 'शुरू करें +30 ज्योति' : 'Start +30 Jyoti')),
            color: completed ? const Color(0xFFC17D3C) : unitColor,
            lipColor: completed ? const Color(0xFF8C5523) : unitLip,
            pointerDx: dx,
            locked: !unlocked,
            onPressedCta: unlocked
                ? () {
                    setState(() => _openCalloutKey = null);
                    widget.onSelectNode(node);
                  }
                : null,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Color ink = isDark ? const Color(0xFFF4EAE2) : const Color(0xFF2D1A0E);
    final Color muted = isDark ? const Color(0xFFCBB6AA) : const Color(0xFF6B3D25);
    final String activeId = widget.state.activeNodeId;
    final bool isHi = widget.isHi;
    final List<int> units = <int>[1, 2, 3, 4];

    return AnimatedBuilder(
      animation: _ambientCtrl,
      builder: (BuildContext context, _) {
        final double phase = reduced ? 0.25 : _ambientCtrl.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: units.map((int unit) {
            final List<LearningPathNode> nodes = kLearningPathNodes
                .where((LearningPathNode n) => n.unit == unit)
                .toList(growable: false);
            final (
              String title,
              String label,
              String desc,
              Color bg,
              Color lip,
              SheepMood defaultMood,
            ) = _unitMeta(unit, isHi);

            final int unitDone = nodes
                .where((LearningPathNode n) =>
                    widget.state.completedNodeIds.contains(n.id))
                .length;
            final bool unitComplete = nodes.isNotEmpty && unitDone == nodes.length;
            final bool hasActiveNode =
                nodes.any((LearningPathNode n) => n.id == activeId);

            // Alternate S-curve direction per unit (odd weaves left, even weaves right)
            final double dir = unit.isOdd ? -1.0 : 1.0;
            final List<double> stoneOffsets = <double>[
              0.0,
              46.0 * dir,
              38.0 * dir,
              0.0,
            ];
            final double chestDx = 66.0 * dir;
            final double mascotDx = -72.0 * dir;

            final bool chestReady = widget.state.isUnitChestReady(unit);
            final bool chestClaimed = widget.state.isUnitChestClaimed(unit);
            final String chestKey = 'chest:$unit';
            final String trophyKey = 'trophy:$unit';

            final SheepMood pedestalMood = _pedestalMoodOverrides[unit] ??
                (unitComplete ? SheepMood.celebrate : defaultMood);

            return Padding(
              key: hasActiveNode ? widget.activeUnitKey : null,
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // ── Duolingo-Style Striped Unit Banner + 3D Guidebook Button ──
                  Container(
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: lip,
                          offset: const Offset(0, 4),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      painter: _UnitBannerStripePainter(
                        shimmerPhase: (hasActiveNode || unitComplete) && !reduced
                            ? phase
                            : -1.0,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    '$label · $unitDone/${nodes.length}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontFamily: 'Newsreader',
                                      fontFamilyFallback: <String>[
                                        'NotoSerifDevanagari',
                                      ],
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    desc,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.white.withValues(alpha: 0.88),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.onOpenStudyPlans != null) ...<Widget>[
                              const SizedBox(width: 12),
                              TactileButton(
                                onPressed: widget.onOpenStudyPlans,
                                color: Colors.white.withValues(alpha: 0.18),
                                lipColor: lip,
                                borderRadius: 14,
                                lipHeight: 3,
                                minHeight: 48,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.32),
                                  width: 1.4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 10,
                                ),
                                child: const Icon(
                                  Icons.menu_book_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // ── First 2 3D Lesson Pucks ────────────────────────────────
                  for (int i = 0; i < nodes.length && i < 2; i++)
                    _buildNodePuckRow(
                      node: nodes[i],
                      dx: stoneOffsets[i % stoneOffsets.length],
                      unitColor: bg,
                      unitLip: lip,
                      activeId: activeId,
                      phase: phase,
                      ink: ink,
                      muted: muted,
                    ),

                  // ── Mid-Unit Stage: 3D Treasure Chest + Mascot Pedestal ────
                  SizedBox(
                    width: double.infinity,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 124),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: <Widget>[
                          // 3D Treasure Chest on the S-curve side
                          Transform.translate(
                            offset: Offset(chestDx, 0),
                            child: DuolingoTreasureChest3D(
                              readyToClaim: chestReady,
                              claimed: chestClaimed,
                              selected: _openCalloutKey == chestKey,
                              unitColor: const Color(0xFFC17D3C),
                              ambientPhase: phase,
                              onTap: () => _toggleCallout(chestKey),
                            ),
                          ),
                          // Awassi Lamb perched on 3D stone pedestal opposite chest
                          Transform.translate(
                            offset: Offset(mascotDx, -2),
                            child: DuolingoMascotPedestal(
                              mood: pedestalMood,
                              ambientPhase: phase,
                              onTap: () {
                                setState(() {
                                  _pedestalMoodOverrides[unit] =
                                      pedestalMood == SheepMood.celebrate
                                          ? defaultMood
                                          : SheepMood.celebrate;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_openCalloutKey == chestKey)
                    DuolingoCalloutPopover(
                      title: chestClaimed
                          ? (isHi ? 'आशीष संदूक खुला!' : 'Blessing Chest Opened!')
                          : (isHi ? 'इकाई आशीष संदूक' : 'Unit Blessing Chest'),
                      subtitle: chestClaimed
                          ? (isHi
                              ? 'आपने इस इकाई के +35 ज्योति प्राप्त कर लिए हैं।'
                              : 'You already collected +35 Grace Sparks from this chest.')
                          : (chestReady
                              ? (isHi
                                  ? 'शाबाश! अपना +35 ज्योति उपहार खोलें।'
                                  : 'Ready! Tap below to collect +35 Grace Sparks.')
                              : (isHi
                                  ? 'खोलने के लिए ऊपर के 2 पड़ाव पूरे करें।'
                                  : 'Complete the 2 stones above to unlock +35 Grace Sparks.')),
                      ctaLabel: chestClaimed
                          ? (isHi ? 'प्राप्त हो चुका' : 'Collected')
                          : (chestReady
                              ? (isHi ? 'संदूक खोलें +35 ज्योति' : 'Open Chest +35 Jyoti')
                              : (isHi ? 'लॉक है' : 'Locked')),
                      color: const Color(0xFFC17D3C),
                      lipColor: const Color(0xFF8C5523),
                      pointerDx: chestDx,
                      locked: !chestReady,
                      onPressedCta: (chestReady && !chestClaimed)
                          ? () async {
                              HapticFeedback.mediumImpact();
                              setState(() {
                                _pedestalMoodOverrides[unit] =
                                    SheepMood.celebrate;
                                _openCalloutKey = null;
                              });
                              await widget.onClaimUnitChest?.call(unit);
                            }
                          : null,
                    ),

                  // ── Remaining 3D Lesson Pucks (Stones 3 & 4) ───────────────
                  for (int i = 2; i < nodes.length; i++)
                    _buildNodePuckRow(
                      node: nodes[i],
                      dx: stoneOffsets[i % stoneOffsets.length],
                      unitColor: bg,
                      unitLip: lip,
                      activeId: activeId,
                      phase: phase,
                      ink: ink,
                      muted: muted,
                    ),

                  // ── Unit Finale: 3D Crowned Gemstone Trophy Chalice ────────
                  const SizedBox(height: 6),
                  Center(
                    child: DuolingoUnitTrophyChalice(
                      unitNumber: unit,
                      unlocked: unitComplete,
                      selected: _openCalloutKey == trophyKey,
                      unitColor: bg,
                      unitLipColor: lip,
                      ambientPhase: phase,
                      onTap: () => _toggleCallout(trophyKey),
                    ),
                  ),
                  if (_openCalloutKey == trophyKey)
                    DuolingoCalloutPopover(
                      title: unitComplete
                          ? (isHi
                              ? 'शाबाश! आपने इकाई $unit को स्वर्णिम बनाया!'
                              : 'Great job! You made Unit $unit Legendary!')
                          : (isHi ? '$label मुकुट ट्रॉफी' : '$label Crown Trophy'),
                      subtitle: unitComplete
                          ? (isHi
                              ? '$title के सभी ${nodes.length} पड़ाव पूर्ण हुए।'
                              : 'All ${nodes.length} lessons in $title are complete.')
                          : (isHi
                              ? 'इस ट्रॉफी को चमकाने के लिए ${nodes.length - unitDone} पड़ाव और पूरे करें।'
                              : 'Complete ${nodes.length - unitDone} more lesson${nodes.length - unitDone == 1 ? '' : 's'} to crown this unit!'),
                      ctaLabel: isHi ? 'अध्ययन गाइड खोलें' : 'Open Unit Guidebook',
                      color: bg,
                      lipColor: lip,
                      pointerDx: 0,
                      locked: !unitComplete,
                      onPressedCta: widget.onOpenStudyPlans != null
                          ? () {
                              setState(() => _openCalloutKey = null);
                              widget.onOpenStudyPlans!();
                            }
                          : null,
                    ),
                ],
              ),
            );
          }).toList(growable: false),
        );
      },
    );
  }
}

/// Paints subtle Duolingo-style diagonal geometric light ribbons + sweeping
/// shimmer highlight across active/completed Unit Banners
/// (matched to `duo_unit_banner_shimmer.riv` & Duolingo `1491541098`).
class _UnitBannerStripePainter extends CustomPainter {
  _UnitBannerStripePainter({required this.shimmerPhase});

  final double shimmerPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stripe = Paint()..color = Colors.white.withValues(alpha: 0.07);
    final Path band1 = Path()
      ..moveTo(size.width * 0.42, 0)
      ..lineTo(size.width * 0.58, 0)
      ..lineTo(size.width * 0.36, size.height)
      ..lineTo(size.width * 0.20, size.height)
      ..close();
    final Path band2 = Path()
      ..moveTo(size.width * 0.66, 0)
      ..lineTo(size.width * 0.75, 0)
      ..lineTo(size.width * 0.53, size.height)
      ..lineTo(size.width * 0.44, size.height)
      ..close();
    canvas.drawPath(band1, stripe);
    canvas.drawPath(band2, stripe);

    // Sweeping shimmer ribbon across the banner during the first half of cycle
    if (shimmerPhase >= 0.0 && shimmerPhase <= 0.58) {
      final double p = shimmerPhase / 0.58;
      final double sx = -size.width * 0.25 + p * (size.width * 1.55);
      final double alpha = math.sin(p * math.pi) * 0.16;
      final Path sheen = Path()
        ..moveTo(sx + 26, 0)
        ..lineTo(sx + 68, 0)
        ..lineTo(sx + 16, size.height)
        ..lineTo(sx - 26, size.height)
        ..close();
      canvas.drawPath(sheen, Paint()..color = Colors.white.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(covariant _UnitBannerStripePainter oldDelegate) =>
      oldDelegate.shimmerPhase != shimmerPhase;
}
