import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../screens/event_details_screen.dart';
import '../services/event_service.dart';
import '../services/todo_service.dart';
import 'form_widgets.dart';

/// Warna dot dalam kalendar.
const Color _eventDot = AppColors.navy;
const Color _todoDot = AppColors.badgeOpen;

const List<String> _months = [
  'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
  'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
];

/// Dashboard admin: kalendar dengan dot event dan to do, senarai event pada
/// tarikh dipilih, dan to do list peribadi admin.
class AdminCalendarSection extends StatefulWidget {
  const AdminCalendarSection({super.key});

  @override
  State<AdminCalendarSection> createState() => _AdminCalendarSectionState();
}

class _AdminCalendarSectionState extends State<AdminCalendarSection> {
  final Stream<List<EventModel>> _events = EventService.instance.watchAll();
  final Stream<List<TodoItem>> _todos = TodoService.instance.watchAll();

  late DateTime _selected = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = DateTime(_selected.year, _selected.month);

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2024),
      lastDate: DateTime(DateTime.now().year + 3),
      helpText: 'Go to date',
    );
    if (picked == null) return;
    setState(() {
      _selected = DateUtils.dateOnly(picked);
      _month = DateTime(picked.year, picked.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      child: StreamBuilder<List<EventModel>>(
        stream: _events,
        builder: (context, eventSnap) {
          return StreamBuilder<List<TodoItem>>(
            stream: _todos,
            builder: (context, todoSnap) {
              final events = eventSnap.data ?? const <EventModel>[];
              final todos = todoSnap.data ?? const <TodoItem>[];
              final eventDays = {
                for (final e in events) DateUtils.dateOnly(e.startAt),
              };
              final todoDays = {
                for (final t in todos)
                  if (!t.done) t.date,
              };
              final dayEvents = events
                  .where((e) => DateUtils.isSameDay(e.startAt, _selected))
                  .toList()
                ..sort((a, b) => a.startAt.compareTo(b.startAt));
              final dayTodos =
              todos.where((t) => DateUtils.isSameDay(t.date, _selected));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _title('Calendar'),
                  const SizedBox(height: 18),
                  _calendarCard(eventDays, todoDays),
                  const SizedBox(height: 22),
                  _title('Events'),
                  Padding(
                    padding: const EdgeInsets.only(left: 14, top: 2),
                    child: Text(
                      Fmt.date(_selected),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFFBDBDBD),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (dayEvents.isEmpty)
                    _emptyCard('No events on this date.')
                  else
                    for (final e in dayEvents) ...[
                      _EventTile(event: e),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(child: _title('To Do List')),
                      TextButton(
                        onPressed: () =>
                            showAddTodoSheet(context, date: _selected),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.cream,
                        ),
                        child: Text(
                          'Add more',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (dayTodos.isEmpty)
                    _emptyCard('No tasks for this date.')
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        children: [
                          for (final t in dayTodos) _TodoRow(item: t),
                        ],
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(left: 14),
    child: Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),
  );

  Widget _emptyCard(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
    ),
  );

  Widget _calendarCard(Set<DateTime> eventDays, Set<DateTime> todoDays) {
    final first = DateTime(_month.year, _month.month);
    final offset = first.weekday - 1; // Isnin sebagai hari pertama
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((offset + daysInMonth) / 7).ceil();
    final today = DateUtils.dateOnly(DateTime.now());

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                onTap: _pickMonth,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(LucideIcons.chevronDown, size: 16),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _changeMonth(-1),
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.chevronLeft, size: 18),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.chevronRight, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _dayCell(
                      DateTime(_month.year, _month.month, r * 7 + c - offset + 1),
                      today,
                      eventDays,
                      todoDays,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legend(_eventDot, 'Event'),
              const SizedBox(width: 18),
              _legend(_todoDot, 'To do'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
      ),
    ],
  );

  Widget _dayCell(
      DateTime day,
      DateTime today,
      Set<DateTime> eventDays,
      Set<DateTime> todoDays,
      ) {
    // DateTime(...) secara automatik melimpah ke bulan sebelum atau selepas
    final inMonth = day.month == _month.month;
    final selected = DateUtils.isSameDay(day, _selected);
    final isToday = DateUtils.isSameDay(day, today);
    final hasEvent = eventDays.contains(day);
    final hasTodo = todoDays.contains(day);

    final textColor = selected
        ? Colors.white
        : inMonth
        ? AppColors.ink
        : const Color(0xFFB0B0B0);

    return GestureDetector(
      onTap: () => setState(() {
        _selected = day;
        if (!inMonth) _month = DateTime(day.year, day.month);
      }),
      child: SizedBox(
        height: 46,
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? AppColors.navy : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !selected
                  ? Border.all(color: AppColors.navy, width: 1.4)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: selected || isToday
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (hasEvent)
                        _dot(selected ? Colors.white : _eventDot),
                      if (hasEvent && hasTodo) const SizedBox(width: 3),
                      if (hasTodo)
                        _dot(selected ? const Color(0xFFB9E3C6) : _todoDot),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 5,
    height: 5,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _EventTile extends StatelessWidget {
  final EventModel event;
  const _EventTile({required this.event});

  @override
  Widget build(BuildContext context) {
    final e = event;
    final draft = e.status == EventStatus.draft;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: e.id == null
            ? null
            : () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailsScreen(eventId: e.id!),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 38,
                decoration: BoxDecoration(
                  color: _eventDot,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Fmt.time(e.startAt)} - ${Fmt.time(e.endAt)}  ·  '
                          '${e.venue}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (draft)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9E9E9E),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Draft',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodoRow extends StatelessWidget {
  final TodoItem item;
  const _TodoRow({required this.item});

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final t = item;
    return InkWell(
      onTap: () async {
        try {
          await TodoService.instance.setDone(t.id, !t.done);
        } on EventException catch (e) {
          if (context.mounted) _toast(context, e.message);
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 4, 2),
        child: Row(
          children: [
            Checkbox(
              value: t.done,
              activeColor: AppColors.navy,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),
              onChanged: (v) async {
                try {
                  await TodoService.instance.setDone(t.id, v ?? false);
                } on EventException catch (e) {
                  if (context.mounted) _toast(context, e.message);
                }
              },
            ),
            Expanded(
              child: Text(
                t.title,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: t.done ? AppColors.muted : AppColors.ink,
                  decoration: t.done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            IconButton(
              onPressed: () async {
                try {
                  await TodoService.instance.delete(t.id);
                  if (context.mounted) _toast(context, 'Task deleted.');
                } on EventException catch (e) {
                  if (context.mounted) _toast(context, e.message);
                }
              },
              visualDensity: VisualDensity.compact,
              icon: const Icon(LucideIcons.x, size: 16, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet tambah to do. Dibuka dari "Add more" atau butang Create.
Future<void> showAddTodoSheet(BuildContext context, {DateTime? date}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.adminBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _AddTodoSheet(initialDate: date),
  );
}

class _AddTodoSheet extends StatefulWidget {
  final DateTime? initialDate;
  const _AddTodoSheet({this.initialDate});

  @override
  State<_AddTodoSheet> createState() => _AddTodoSheetState();
}

class _AddTodoSheetState extends State<_AddTodoSheet> {
  final _title = TextEditingController();
  late DateTime _date = DateUtils.dateOnly(widget.initialDate ?? DateTime.now());
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024),
      lastDate: DateTime(DateTime.now().year + 3),
    );
    if (picked != null) setState(() => _date = DateUtils.dateOnly(picked));
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await TodoService.instance.add(_title.text, _date);
      if (mounted) Navigator.pop(context);
    } on EventException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Add To Do',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const FieldLabel('Task', required: true),
            PillTextField(
              controller: _title,
              hint: 'What do you need to do?',
            ),
            const FieldLabel('Date', required: true),
            PillPicker(
              value: Fmt.dateShort(_date),
              hint: 'Select date',
              icon: LucideIcons.calendarDays,
              onTap: _pickDate,
            ),
            const SizedBox(height: 22),
            BlackPillButton(
              label: 'Add Task',
              loading: _busy,
              onPressed: _title.text.trim().isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}