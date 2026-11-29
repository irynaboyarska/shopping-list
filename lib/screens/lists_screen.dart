import 'package:flutter/material.dart';

import '../models/shopping_list.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/shopping_service.dart';
import 'items_screen.dart';
import 'login_screen.dart';

class ListsScreen extends StatefulWidget {
  final User user;

  const ListsScreen({super.key, required this.user});

  @override
  State<ListsScreen> createState() => _ListsScreenState();
}

class _ListsScreenState extends State<ListsScreen> {
  late Future<List<ListSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ListSummary>> _load() =>
      ShoppingService.instance.getLists(widget.user.id!);

  void _reload() {
    final future = _load();
    setState(() {
      _future = future;
    });
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _createList() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _TitleDialog(dialogTitle: 'Новий список'),
    );
    if (title == null) return;
    await ShoppingService.instance.createList(widget.user.id!, title);
    _reload();
  }

  Future<void> _renameList(ShoppingList list) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _TitleDialog(
        dialogTitle: 'Перейменувати список',
        initialValue: list.title,
      ),
    );
    if (title == null) return;
    await ShoppingService.instance.renameList(list.id!, title);
    _reload();
  }

  Future<void> _deleteList(ShoppingList list) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити список?'),
        content: Text(
          'Список "${list.title}" і всі його товари буде видалено.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ShoppingService.instance.deleteList(list.id!);
    _reload();
  }

  Future<void> _openList(ShoppingList list) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ItemsScreen(list: list)));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мої списки'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Вийти',
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createList,
        icon: const Icon(Icons.add),
        label: const Text('Новий список'),
      ),
      body: FutureBuilder<List<ListSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Помилка: ${snapshot.error}'));
          }
          final lists = snapshot.data ?? [];
          if (lists.isEmpty) {
            return const Center(
              child: Text(
                'Списків поки немає.\nНатисни "Новий список".',
                textAlign: TextAlign.center,
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: lists.length,
            itemBuilder: (context, index) {
              final summary = lists[index];
              final progress = summary.totalItems == 0
                  ? 0.0
                  : summary.boughtItems / summary.totalItems;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  title: Text(summary.list.title),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Куплено ${summary.boughtItems} з ${summary.totalItems}',
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: progress),
                      ],
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'rename') _renameList(summary.list);
                      if (value == 'delete') _deleteList(summary.list);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text('Перейменувати'),
                      ),
                      PopupMenuItem(value: 'delete', child: Text('Видалити')),
                    ],
                  ),
                  onTap: () => _openList(summary.list),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TitleDialog extends StatefulWidget {
  final String dialogTitle;
  final String initialValue;

  const _TitleDialog({required this.dialogTitle, this.initialValue = ''});

  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState extends State<_TitleDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Введіть назву');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.dialogTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Назва списку',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Скасувати'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Зберегти')),
      ],
    );
  }
}
