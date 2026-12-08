import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:english_app/core/services/haptic_service.dart';
import 'package:english_app/features/lesson/domain/models/effortless_rule_model.dart';

class RulesCoachScreen extends StatelessWidget {
  const RulesCoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4B4B4B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "7 RULES COACH (GÓC LUYỆN TẬP)",
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF2B2B2B),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          itemCount: EffortlessRule.allRules.length,
          itemBuilder: (context, index) {
            final rule = EffortlessRule.allRules[index];
            return _buildRuleCard(context, rule);
          },
        ),
      ),
    );
  }

  Widget _buildRuleCard(BuildContext context, EffortlessRule rule) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: rule.themeColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(rule.icon, color: rule.themeColor, size: 26),
        ),
        title: Text(
          "Quy tắc ${rule.ruleNumber}",
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: rule.themeColor,
            letterSpacing: 0.8,
          ),
        ),
        subtitle: Text(
          rule.title,
          style: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF2B2B2B),
          ),
        ),
        onExpansionChanged: (expanded) {
          if (expanded) HapticService.selection();
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 16, color: Color(0xFFEEEEEE)),
                Text(
                  rule.subtitle,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFF888888),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  rule.description,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4B4B4B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: rule.themeColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: rule.themeColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    rule.actionTip,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}