import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../data/models/calculation_result.dart';
import '../../data/models/concrete_grade.dart';
import '../../data/services/project_service.dart';
import '../../providers/auth_provider.dart';
import '../calculator/result_screen.dart';
import 'admin_project_detail_screen.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class ProjectsView extends StatefulWidget {
  final bool showAll; // True for Admin to see everyone's projects
  const ProjectsView({super.key, this.showAll = false});

  @override
  State<ProjectsView> createState() => _ProjectsViewState();
}

class _ProjectsViewState extends State<ProjectsView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final primaryColor = theme.textTheme.bodyLarge?.color ?? Colors.white;

    if (user == null) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Text(
                widget.showAll ? l10n.allProjects : l10n.projects,
                style: GoogleFonts.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
            ),
            _buildSearchBar(context, primaryColor),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<List<CalculationResult>>(
                stream: widget.showAll
                    ? ProjectService().allProjectsStream()
                    : ProjectService().userProjectsStream(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: theme.colorScheme.secondary));
                  }
                  var projects = snapshot.data ?? [];
                  
                  if (_query.isNotEmpty) {
                    projects = projects.where((p) => 
                      p.projectName.toLowerCase().contains(_query.toLowerCase())
                    ).toList();
                  }

                  if (projects.isEmpty) {
                    return _buildEmptyState(context, primaryColor);
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                    itemCount: projects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _ProjectCard(
                        result: projects[index],
                        theme: theme,
                        primaryColor: primaryColor,
                        isAdmin: widget.showAll,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, Color primaryColor) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        onChanged: (v) => setState(() => _query = v),
        style: GoogleFonts.cairo(fontSize: 13, color: primaryColor),
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.projectsSearchHint,
          hintStyle: GoogleFonts.cairo(fontSize: 13, color: Colors.grey),
          prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey, size: 18),
          filled: true,
          fillColor: theme.cardColor.withOpacity(0.8),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(100),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(100),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, Color primaryColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📁', style: TextStyle(fontSize: 44)),
          const SizedBox(height: 10),
          Text(
            AppLocalizations.of(context)!.projectsEmpty,
            style: GoogleFonts.cairo(color: primaryColor, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final CalculationResult result;
  final ThemeData theme;
  final Color primaryColor;
  final bool isAdmin;
  const _ProjectCard({required this.result, required this.theme, required this.primaryColor, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    final grade = result.concreteGrade;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => isAdmin
              ? AdminProjectDetailScreen(result: result)
              : ResultScreen(result: result),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))
          ],
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: grade.color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text(grade.label,
                style: GoogleFonts.cairo(color: grade.color, fontSize: 11, fontWeight: FontWeight.w800))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(result.projectName,
                style: GoogleFonts.cairo(color: primaryColor, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              '${result.quantities.concreteWithWaste} ${AppLocalizations.of(context)!.projectsUnitM3} • ${result.quantities.cementBags.ceil()} ${AppLocalizations.of(context)!.projectsUnitBag} • ${result.quantities.steelTons} ${AppLocalizations.of(context)!.projectsUnitTon}',
              style: GoogleFonts.cairo(color: primaryColor.withOpacity(0.5), fontSize: 11),
            ),
          ])),
          Icon(Icons.arrow_forward_ios_rounded, color: primaryColor.withOpacity(0.2), size: 14),
        ]),
      ),
    );
  }
}
