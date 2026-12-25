import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../app/data.dart';
import 'ui.dart';

Widget field(
  String label,
  TextEditingController controller, {
  String? hint,
  TextInputType? keyboard,
  String? Function(String?)? validate,
  int lines = 1,
  String? suffix,
  int? maxLength,
}) => TextFormField(
  controller: controller,
  decoration: InputDecoration(
    labelText: label,
    hintText: hint,
    suffixText: suffix,
  ),
  keyboardType: keyboard,
  validator: validate ?? requiredText,
  maxLines: lines,
  maxLength: maxLength,
  autovalidateMode: AutovalidateMode.onUserInteraction,
);

class MaterialEntry {
  MaterialEntry([this.material, String quantity = '', String amount = ''])
    : weight = TextEditingController(text: quantity),
      price = TextEditingController(text: amount);
  String? material;
  final TextEditingController weight, price;
  void dispose() {
    weight.dispose();
    price.dispose();
  }

  Data toJson() => {
    'material': material,
    'jumlah': weight.text.trim().replaceAll(',', '.'),
    'harga_rp': price.text.trim(),
  };
}

class MaterialInputs extends StatelessWidget {
  const MaterialInputs({
    super.key,
    required this.entries,
    required this.catalog,
    required this.onChange,
    this.selling = false,
  });
  final List<MaterialEntry> entries;
  final List<Data> catalog;
  final VoidCallback onChange;
  final bool selling;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in entries) ...[
        Panel(
          key: ObjectKey(entry),
          padding: const EdgeInsets.all(13),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue:
                          catalog.any((m) => m['id'] == entry.material)
                          ? entry.material
                          : null,
                      decoration: const InputDecoration(labelText: 'Material'),
                      items: [
                        for (final m in catalog)
                          DropdownMenuItem(
                            value: str(m['id']),
                            child: Text(
                              '${m['nama']} · ${m['satuan']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (id) {
                        entry.material = id;
                        onChange();
                      },
                      validator: (id) => id == null
                          ? 'Pilih material.'
                          : entries
                                    .where((other) => other.material == id)
                                    .length >
                                1
                          ? 'Material sudah dipilih.'
                          : null,
                    ),
                  ),
                  if (entries.length > 1)
                    IconButton(
                      tooltip: 'Hapus baris material',
                      icon: const Icon(LucideIcons.trash2),
                      onPressed: () {
                        entries.remove(entry);
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => entry.dispose(),
                        );
                        onChange();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final match = catalog
                      .where((m) => m['id'] == entry.material)
                      .firstOrNull;
                  final weight = field(
                    'Hasil timbang',
                    entry.weight,
                    hint: 'Contoh 2,5',
                    suffix: match == null ? null : str(match['satuan']),
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validate: (v) =>
                        normalizeQuantity(
                              str(v),
                              match?['presisi'] as int? ?? 3,
                            ) ==
                            null
                        ? 'Masukkan jumlah positif (maks. ${match?['presisi'] ?? 3} desimal).'
                        : null,
                  );
                  if (!selling) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        weight,
                        if (match != null) Text(hargaLabel(match)),
                      ],
                    );
                  }
                  final price = field(
                    'Harga jual per satuan',
                    entry.price,
                    keyboard: TextInputType.number,
                    validate: positiveMoney,
                    suffix: 'Rp',
                  );
                  return Column(
                    children: [weight, const SizedBox(height: 10), price],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: catalog.length <= entries.length || entries.length >= 50
              ? null
              : () {
                  entries.add(MaterialEntry());
                  onChange();
                },
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text('Tambah material'),
        ),
      ),
    ],
  );
}

class WibPicker extends StatelessWidget {
  const WibPicker({
    super.key,
    required this.date,
    required this.time,
    required this.onDate,
    required this.onTime,
  });
  final DateTime date;
  final TimeOfDay? time;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<TimeOfDay>? onTime;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      OutlinedButton.icon(
        icon: const Icon(LucideIcons.calendarDays, size: 16),
        label: Text(dateLabel(dateIso(date))),
        onPressed: () async {
          final value = await showDatePicker(
            context: context,
            useRootNavigator: false,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
            initialDate: date,
          );
          if (context.mounted && value != null) onDate(value);
        },
      ),
      if (time != null)
        OutlinedButton.icon(
          icon: const Icon(LucideIcons.clock3, size: 16),
          label: Text('${two(time!.hour)}.${two(time!.minute)} WIB'),
          onPressed: () async {
            final value = await showTimePicker(
              context: context,
              useRootNavigator: false,
              initialTime: time!,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(alwaysUse24HourFormat: true),
                child: child!,
              ),
            );
            if (context.mounted && value != null) onTime?.call(value);
          },
        ),
    ],
  );
}

Future<Data?> editTransaction(
  BuildContext context, {
  required String title,
  required String operation,
  required FormParts parts,
  String submit = 'Simpan',
}) => showDialog<Data>(
  context: context,
  useRootNavigator: false,
  barrierDismissible: false,
  builder: (context) => _TransactionDialog(
    title: title,
    operation: operation,
    parts: parts,
    submit: submit,
  ),
);

typedef FormParts =
    ({List<Widget> fields, Data Function() values, void Function()? dispose})
    Function(BuildContext context, VoidCallback refresh);

class _TransactionDialog extends ConsumerStatefulWidget {
  const _TransactionDialog({
    required this.title,
    required this.operation,
    required this.parts,
    required this.submit,
  });
  final String title, operation, submit;
  final FormParts parts;
  @override
  ConsumerState<_TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends ConsumerState<_TransactionDialog> {
  final form = GlobalKey<FormState>();
  final key = const Uuid().v4();
  bool busy = false;
  String? error;
  Data? pending;
  void Function()? cleanup;
  @override
  void dispose() {
    cleanup?.call();
    super.dispose();
  }

  Future<void> send(Data Function() values) async {
    if (busy || (pending == null && !form.currentState!.validate())) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final payload = pending ?? {...values(), 'kunci': key};
      pending = payload;
      final result = asData(
        await ref.read(storeProvider).rpc(widget.operation, payload),
      );
      if (mounted) {
        ref.invalidate(readProvider);
        ref.invalidate(previewProvider);
        setState(() => busy = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.pop(context, result);
        });
      }
    } catch (e) {
      final message = errorMessage(e);
      if (message !=
          'Layanan belum merespons. Periksa koneksi lalu coba lagi.') {
        pending = null;
      }
      if (mounted) {
        setState(() {
          error = message;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final parts = widget.parts(context, () => setState(() {}));
    cleanup = parts.dispose;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 490,
          child: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    FeedbackLine(error!, error: true),
                    const SizedBox(height: 14),
                  ],
                  if (pending != null && !busy)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Coba lagi untuk memeriksa hasil permintaan yang sama.',
                      ),
                    ),
                  AbsorbPointer(
                    absorbing: busy || pending != null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: parts.fields,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: busy ? null : () => send(parts.values),
            child: Text(
              busy
                  ? 'Menyimpan…'
                  : pending != null
                  ? 'Coba lagi'
                  : widget.submit,
            ),
          ),
        ],
      ),
    );
  }
}
