import 'package:flutter/material.dart';

import '../models/item.dart';
import '../services/items_service.dart';

class ItemFormScreen extends StatefulWidget {
  final int listId;
  final Item? item;

  const ItemFormScreen({super.key, required this.listId, this.item});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _plannedController;
  late final TextEditingController _boughtController;
  late final TextEditingController _priceController;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _plannedController = TextEditingController(
      text: (item?.plannedQty ?? 1).toString(),
    );
    _boughtController = TextEditingController(
      text: (item?.boughtQty ?? 0).toString(),
    );
    _priceController = TextEditingController(
      text: item?.price == null ? '' : item!.price!.toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plannedController.dispose();
    _boughtController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final planned = int.parse(_plannedController.text.trim());
    final bought = _isEdit ? int.parse(_boughtController.text.trim()) : 0;
    final priceText = _priceController.text.trim().replaceAll(',', '.');
    final price = priceText.isEmpty ? null : double.parse(priceText);

    final item = Item(
      id: widget.item?.id,
      listId: widget.listId,
      name: _nameController.text.trim(),
      plannedQty: planned,
      boughtQty: bought,
      isBought: bought >= planned,
      price: price,
    );

    try {
      if (_isEdit) {
        await ItemsService.instance.updateItem(item);
      } else {
        await ItemsService.instance.addItem(item);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Не вдалося зберегти: $e';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Редагувати товар' : 'Новий товар')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      autofocus: !_isEdit,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Назва товару',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Введіть назву';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _plannedController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Кількість за планом',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final n = int.tryParse(value?.trim() ?? '');
                        if (n == null || n < 1) {
                          return 'Введіть ціле число від 1';
                        }
                        return null;
                      },
                    ),
                    if (_isEdit) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _boughtController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Куплено фактично',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final n = int.tryParse(value?.trim() ?? '');
                          if (n == null || n < 0) {
                            return 'Введіть ціле число від 0';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Ціна за одиницю, грн (необов\'язково)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final v = (value ?? '').trim().replaceAll(',', '.');
                        if (v.isEmpty) return null;
                        final n = double.tryParse(v);
                        if (n == null || n < 0) return 'Некоректна ціна';
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Зберегти'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
