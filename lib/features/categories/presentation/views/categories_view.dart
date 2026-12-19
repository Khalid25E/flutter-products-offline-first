import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/category_model.dart';
import '../controllers/category_controller.dart';

class CategoriesView extends GetView<CategoryController> {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('categories_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              onPressed: controller.isSyncing.value ? null : controller.sync,
              tooltip: 'sync_button'.tr,
              icon: controller.isSyncing.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.categories.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.categories.isEmpty) {
          return RefreshIndicator(
            onRefresh: controller.sync,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.category_outlined,
                            size: 40,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'no_categories_title'.tr,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'no_categories_subtitle'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.sync,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: controller.categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final category = controller.categories[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.primary.withValues(
                      alpha: 0.12,
                    ),
                    child: Icon(
                      Icons.category_outlined,
                      color: colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: controller.isOwner
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'edit'.tr,
                              onPressed: () =>
                                  _openCategoryDialog(context, category),
                              icon: Icon(
                                Icons.edit_outlined,
                                color: colorScheme.primary,
                              ),
                            ),
                            IconButton(
                              tooltip: 'delete'.tr,
                              onPressed: () => _confirmDelete(context, category),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: colorScheme.error,
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              );
            },
          ),
        );
      }),
      floatingActionButton: controller.isOwner
          ? FloatingActionButton.extended(
              onPressed: () => _openCategoryDialog(context, null),
              icon: const Icon(Icons.add_rounded),
              label: Text('add_category'.tr),
            )
          : null,
    );
  }

  Future<void> _openCategoryDialog(
    BuildContext context,
    CategoryModel? category,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: category?.name ?? '');
    final isEditing = category != null;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isEditing ? 'edit_category_title'.tr : 'add_category_title'.tr,
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            autofocus: true,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'val_category_name_required'.tr;
              if (text.length < 2) return 'val_category_name_short'.tr;
              return null;
            },
            decoration: InputDecoration(
              labelText: 'category_name_label'.tr,
              hintText: 'category_name_hint'.tr,
              prefixIcon: const Icon(Icons.category_outlined),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('cancel'.tr),
          ),
          Obx(
            () => FilledButton(
              onPressed: controller.isSubmitting.value
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final ok = isEditing
                          ? await controller.editCategory(
                              category,
                              nameController.text.trim(),
                            )
                          : await controller.addCategory(
                              nameController.text.trim(),
                            );
                      if (ok && dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    },
              style: FilledButton.styleFrom(minimumSize: const Size(100, 42)),
              child: Text(isEditing ? 'save_changes'.tr : 'save'.tr),
            ),
          ),
        ],
      ),
    );
    nameController.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CategoryModel category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('delete_category_title'.tr),
        content: Text(
          'delete_category_confirm'.trParams({'name': category.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(88, 42),
            ),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deleteCategory(category);
    }
  }
}
