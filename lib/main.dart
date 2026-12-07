import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF38BDF8);

void main() => runApp(const SafhaApp());

class SafhaApp extends StatelessWidget {
  const SafhaApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Book {
  Book(this.title, this.total, {this.read = 0});
  String title;
  int total;
  int read;
  Map<String, dynamic> toJson() => {'t': title, 'p': total, 'r': read};
  static Book from(Map<String, dynamic> j) => Book(j['t'] as String, j['p'] as int, read: j['r'] as int);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Book> books = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('safha.books');
    setState(() {
      ar = p.getBool('safha.ar') ?? false;
      books = raw == null
          ? <Book>[]
          : (jsonDecode(raw) as List).map((e) => Book.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('safha.books', jsonEncode(books.map((b) => b.toJson()).toList()));
  }

  Future<void> _addBook() async {
    final t = TextEditingController();
    final p = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('New book', 'كتاب جديد')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: t, decoration: InputDecoration(labelText: s.t('Title', 'العنوان'))),
            const SizedBox(height: 10),
            TextField(
                controller: p,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: s.t('Pages', 'عدد الصفحات'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    setState(() => books.add(Book(t.text.trim(), int.tryParse(p.text.trim()) ?? 0)));
    _save();
  }

  Future<void> _pages(Book b) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('Pages read now', 'صفحات قريتها دلوقتي')),
          content: TextField(
              controller: c,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('Pages', 'صفحات'))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    final n = int.tryParse(c.text.trim());
    if (ok != true || n == null) return;
    setState(() => b.read = b.read + n);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final totalRead = books.fold<int>(0, (p, b) => p + b.read);
    final finished = books.where((b) => b.total > 0 && b.read >= b.total).length;
    return Screen(
      title: 'SAFHA',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('safha.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Pages, not promises.', 'صفحات، مش وعود.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Add the book and log the pages when you stop. The bar says how much is left.',
                  'ضيف الكتاب وسجّل الصفحات لما تقف. الشريط يقول فاضل قد إيه.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _stat(s.t('Pages read', 'صفحات مقروءة'), '$totalRead', Colors.white)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Books', 'كتب'), '${books.length}', _accent)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Finished', 'خلصت'), '$finished', const Color(0xFF4ADE80))),
          ]),
          const SizedBox(height: 16),
          Solid(label: s.t('Add a book', 'ضيف كتاب'), accent: _accent, icon: Icons.menu_book, onTap: _addBook),
          const SizedBox(height: 20),
          if (books.isEmpty)
            Panel(
                child: Text(s.t('No books yet.', 'مفيش كتب لسه.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...books.map((b) {
            final p = b.total == 0 ? 0.0 : (b.read / b.total).clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text(b.title,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                      onPressed: () {
                        setState(() => books.remove(b));
                        _save();
                      },
                    ),
                  ]),
                  Text('${b.read} / ${b.total} ${s.t('pages', 'صفحة')}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8C96AE))),
                  const SizedBox(height: 10),
                  Bar(value: p, accent: _accent),
                  const SizedBox(height: 6),
                  Row(children: [
                    Text('${(p * 100).round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const Spacer(),
                    TextButton(onPressed: () => _pages(b), child: Text(s.t('Add pages', 'ضيف صفحات'))),
                  ]),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Panel(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 2, style: const TextStyle(fontSize: 10, color: Color(0xFF8C96AE), height: 1.3)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        ]),
      );
}
