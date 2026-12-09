import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'event_service.dart';

/// Satu tugasan dalam to do list admin, terikat pada satu tarikh.
class TodoItem {
  final String id;
  final String title;
  final DateTime date;
  final bool done;
  final DateTime? createdAt;

  const TodoItem({
    required this.id,
    required this.title,
    required this.date,
    required this.done,
    this.createdAt,
  });

  factory TodoItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final date = d['date'] is Timestamp
        ? (d['date'] as Timestamp).toDate()
        : DateTime.now();
    return TodoItem(
      id: doc.id,
      title: (d['title'] as String?) ?? '',
      date: DateTime(date.year, date.month, date.day),
      done: (d['done'] as bool?) ?? false,
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}

/// To do list peribadi setiap admin: users/{uid}/todos
class TodoService {
  TodoService._();
  static final TodoService instance = TodoService._();

  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser?.uid ?? '_')
      .collection('todos');

  Stream<List<TodoItem>> watchAll() => _col.snapshots().map((s) {
    final list = s.docs.map(TodoItem.fromDoc).toList()
      ..sort((a, b) {
        // Belum siap dulu, kemudian ikut masa dicipta
        if (a.done != b.done) return a.done ? 1 : -1;
        return (a.createdAt ?? DateTime(2000))
            .compareTo(b.createdAt ?? DateTime(2000));
      });
    return list;
  });

  Future<void> add(String title, DateTime date) async {
    final clean = title.trim();
    if (clean.isEmpty) throw const EventException('Please enter a task.');
    if (clean.length > 120) {
      throw const EventException('Task is too long (max 120 characters).');
    }
    try {
      await _col.add({
        'title': clean,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'done': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw EventException('Could not add the task (${e.code}).');
    }
  }

  Future<void> setDone(String id, bool done) async {
    try {
      await _col.doc(id).update({'done': done});
    } on FirebaseException catch (e) {
      throw EventException('Could not update the task (${e.code}).');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _col.doc(id).delete();
    } on FirebaseException catch (e) {
      throw EventException('Could not delete the task (${e.code}).');
    }
  }
}