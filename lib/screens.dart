import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core.dart';
import 'main.dart';

const glow = LinearGradient(colors: [Color(0xFF7B2FF7), Color(0xFF2F9BFF)]);

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: Text(['استوديو الذكاء', 'المحادثة', 'المزوّدون'][tab])),
          body: [home(), const Chat(), const Providers()][tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
              NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'المحادثة'),
              NavigationDestination(icon: Icon(Icons.key_outlined), label: 'المزوّدون'),
            ],
          ),
        ),
      );

  Widget home() => ListView(padding: const EdgeInsets.all(20), children: [
        const Text('مساعدك الذكي\nجاهز للمساعدة',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.4)),
        const SizedBox(height: 24),
        for (final c in [
          ('ابدأ محادثة', '${store.messages.length} رسالة محفوظة', Icons.auto_awesome, 1),
          ('مزوّدو الذكاء', '${store.active.length} مفعّل', Icons.hub_outlined, 2),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Ink(
              decoration: BoxDecoration(gradient: glow, borderRadius: BorderRadius.circular(24)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(20),
                leading: Icon(c.$3),
                title: Text(c.$1),
                subtitle: Text(c.$2),
                onTap: () => setState(() => tab = c.$4),
              ),
            ),
          ),
      ]);
}

class Chat extends StatefulWidget {
  const Chat({super.key});
  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  static bool busy = false;

  Future<void> send() async {
    final p = store.current, text = input.text.trim();
    if (p == null || text.isEmpty || busy) return;
    input.clear();
    final history = store.messages;
    history.add({'role': 'user', 'content': text});
    setState(() => busy = true);
    await store.save();
    try {
      final reply = await p.chat(history);
      history.add({'role': 'assistant', 'content': reply});
    } catch (e) {
      history.removeLast();
      input.text = text;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
    busy = false;
    await store.save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = store.current;
    if (p == null) return const Center(child: Text('أضف مزوّدًا من تبويب المزوّدين أولًا'));
    final msgs = store.messages.reversed.toList();
    return Column(children: [
      Row(children: [
        const SizedBox(width: 16),
        Expanded(
          child: DropdownButton<Provider>(
            isExpanded: true,
            value: p,
            items: [for (final x in store.active) DropdownMenuItem(value: x, child: Text('${x.name} · ${x.model}'))],
            onChanged: busy ? null : (x) => setState(() => store.selected = store.active.indexOf(x!)),
          ),
        ),
        IconButton(
          tooltip: 'محادثة جديدة (تمسح الحالية)',
          icon: const Icon(Icons.delete_outline),
          onPressed: busy ? null : () { store.messages = []; store.save(); },
        ),
      ]),
      Expanded(
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.all(12),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final me = msgs[i]['role'] == 'user';
            return Align(
              alignment: me ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
              child: GestureDetector(
                onLongPress: () => Clipboard.setData(ClipboardData(text: msgs[i]['content']!)),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      gradient: me ? glow : null,
                      color: me ? null : const Color(0xFF1B1928),
                      borderRadius: BorderRadius.circular(18)),
                  child: SelectableText(msgs[i]['content']!),
                ),
              ),
            );
          },
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          Expanded(child: TextField(controller: input, minLines: 1, maxLines: 5,
              decoration: const InputDecoration(hintText: 'اكتب رسالتك', border: OutlineInputBorder()))),
          IconButton.filled(onPressed: busy ? null : send, icon: const Icon(Icons.send)),
        ]),
      ),
    ]);
  }
}

class Providers extends StatelessWidget {
  const Providers({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => edit(context, null), label: const Text('إضافة مزوّد'), icon: const Icon(Icons.add)),
        body: ListView(children: [
          for (final p in store.providers)
            ListTile(
              title: Text(p.name),
              subtitle: Text(p.model),
              onTap: () => edit(context, p),
              trailing: Switch(value: p.enabled, onChanged: (v) { p.enabled = v; store.save(); }),
            ),
        ]),
      );

  void edit(BuildContext context, Provider? old) => showModalBottomSheet(
      context: context, isScrollControlled: true, builder: (_) => Editor(old));
}

class Editor extends StatefulWidget {
  final Provider? old;
  const Editor(this.old, {super.key});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final name = TextEditingController(text: widget.old?.name);
  late final url = TextEditingController(text: widget.old?.baseUrl);
  late final key = TextEditingController(text: widget.old?.apiKey);
  late final model = TextEditingController(text: widget.old?.model);
  late String type = widget.old?.type ?? 'openai';
  String status = '';
  List<String> found = [];

  Provider get draft => Provider(name.text.trim(), url.text.trim(), key.text.trim(),
      model.text.trim(), type, widget.old?.enabled ?? true);

  Future<void> test() async {
    setState(() => status = 'جارٍ الاختبار…');
    try {
      final m = await draft.models();
      if (mounted) setState(() { found = m; status = 'متصل، ${m.length} نموذج'; });
    } catch (e) {
      if (mounted) setState(() => status = '$e');
    }
  }

  Widget field(TextEditingController c, String label, {bool secret = false}) => TextField(
      controller: c, obscureText: secret, autocorrect: false, enableSuggestions: !secret,
      textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: label));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          Wrap(spacing: 6, children: [
            for (final e in presets.entries)
              ActionChip(label: Text(e.key), onPressed: () => setState(() {
                    name.text = e.key; url.text = e.value[0]; type = e.value[1];
                    model.clear(); found = [];
                  })),
          ]),
          field(name, 'الاسم'),
          field(url, 'رابط API الأساسي'),
          field(key, 'مفتاح API', secret: true),
          field(model, 'اسم النموذج'),
          if (found.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              hint: const Text('اختر من النماذج المتاحة'),
              items: [for (final m in found) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (m) => setState(() => model.text = m!),
            ),
          SelectableText(status),
          OverflowBar(spacing: 8, children: [
            TextButton(onPressed: test, child: const Text('اختبار الاتصال')),
            if (widget.old != null)
              TextButton(
                  onPressed: () { store.providers.remove(widget.old); store.save(); Navigator.pop(context); },
                  child: const Text('حذف')),
            FilledButton(
              onPressed: () {
                final d = draft;
                if (d.name.isEmpty || d.apiKey.isEmpty || d.model.isEmpty || !d.baseUrl.startsWith('https://')) {
                  setState(() => status = 'أكمل كل الحقول، والرابط يبدأ بـ https');
                  return;
                }
                final i = widget.old == null ? -1 : store.providers.indexOf(widget.old!);
                i < 0 ? store.providers.add(d) : store.providers[i] = d;
                store.save();
                Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ]),
        ]),
      );
}
