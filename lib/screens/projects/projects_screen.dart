import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/project_card.dart';
import '../../core/widgets/store_guard.dart';
import '../../state/renovation_store.dart';
import '../forms/project_form_screen.dart';
import 'project_details_screen.dart';

/// Список проєктів ремонту. Дані беруться зі спільного стану (Provider),
/// список будується лінивo через SliverList.separated у CustomScrollView.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final placeholder =
        StoreGuard.placeholder(context, store, requireProject: false);
    final projects = store.projects;
    final activeId = store.activeProject?.id;

    return AppShell(
      selected: NavItem.projects,
      title: 'Мої проєкти',
      subtitle: 'Оберіть проєкт ремонту, щоб переглянути деталі',
      actions: [
        AppButton(
          label: 'Створити проєкт',
          icon: Icons.add,
          expanded: false,
          onPressed: store.isReady ? () => ProjectFormScreen.open(context) : null,
        ),
      ],
      slivers: [
        if (placeholder != null)
          SliverToBoxAdapter(child: placeholder)
        else if (projects.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              message: 'Проєктів ще немає. Натисніть «Створити проєкт».',
              icon: Icons.folder_open_outlined,
            ),
          )
        else
          SliverList.separated(
            itemCount: projects.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final project = projects[index];
              return ProjectCard(
                project: project,
                spent: store.spentOn(project.id),
                progress: store.progressOf(project.id),
                isActive: project.id == activeId,
                onTap: () => ProjectDetailsScreen.open(context, project.id),
              );
            },
          ),
      ],
    );
  }
}
