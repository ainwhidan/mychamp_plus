import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import 'preview_event_screen.dart';

/// Guna untuk create event baru dan edit event sedia ada.
class CreateEventScreen extends StatefulWidget {
  final EventModel? existing;
  const CreateEventScreen({super.key, this.existing});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  // Tukar senarai ni ikut kategori MyChamp UPSI
  static const List<String> categories = [
    'Academic',
    'Leadership',
    'Sports',
    'Cultural & Arts',
    'Community Service',
    'Entrepreneurship',
    'Religious',
    'Others',
  ];

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _limit = TextEditingController();
  final _fee = TextEditingController();
  final _points = TextEditingController();

  String? _category;
  String? _poster;
  String? _bankQr;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  TimeOfDay? _checkInOpen;
  TimeOfDay? _checkInClose;
  bool? _isPaid;
  EventVisibility _visibility = EventVisibility.public;
  bool _saving = false;

  bool get _isEdit => widget.existing?.id != null;

  @override
  void initState() {
    super.initState();
    // Bina semula setiap kali admin menaip, supaya butang aktif atau tidak
    // ikut sama ada medan wajib dah lengkap
    for (final c in [_name, _description, _venue, _limit, _fee, _points]) {
      c.addListener(_refresh);
    }
    final e = widget.existing;
    if (e == null) return;
    _name.text = e.title;
    _description.text = e.description;
    _venue.text = e.venue;
    _limit.text = e.capacity > 0 ? '${e.capacity}' : '';
    _points.text = e.points > 0 ? '${e.points}' : '';
    _fee.text = e.isPaid ? e.fee.toStringAsFixed(2) : '';
    _category = categories.contains(e.category) ? e.category : null;
    _poster = e.posterBase64;
    _bankQr = e.bankQrBase64;
    _date = DateTime(e.startAt.year, e.startAt.month, e.startAt.day);
    _start = TimeOfDay.fromDateTime(e.startAt);
    _end = TimeOfDay.fromDateTime(e.endAt);
    _checkInOpen = TimeOfDay.fromDateTime(e.checkInOpenAt);
    _checkInClose = TimeOfDay.fromDateTime(e.checkInCloseAt);
    _isPaid = e.isPaid;
    _visibility = e.visibility;
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _venue.dispose();
    _limit.dispose();
    _fee.dispose();
    _points.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  DateTime _combine(TimeOfDay t) =>
      DateTime(_date!.year, _date!.month, _date!.day, t.hour, t.minute);

  // ---------- Pickers ----------

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 1);
    final initial = _date ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay? current) {
    return showTimePicker(
      context: context,
      initialTime: current ?? const TimeOfDay(hour: 9, minute: 0),
    );
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final c in categories)
              ListTile(
                title: Text(c),
                trailing: c == _category
                    ? const Icon(LucideIcons.check, color: AppColors.navy)
                    : null,
                onTap: () => Navigator.pop(sheetContext, c),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _category = picked);
  }

  Future<void> _pickImage({required bool poster}) async {
    try {
      final data = await EventService.instance.pickImageBase64(
        maxWidth: poster ? 900 : 700,
        quality: poster ? 70 : 85,
      );
      if (data == null) return;
      setState(() {
        if (poster) {
          _poster = data;
        } else {
          _bankQr = data;
        }
      });
    } on EventException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Could not open photos. Please allow photo access.');
    }
  }

  // ---------- Validation ----------

  /// full: false untuk Save Draft (cukup nama, tarikh dan masa).
  String? _validate({required bool full}) {
    if (_name.text.trim().isEmpty) return 'Please enter the event name.';
    if (_date == null) return 'Please choose the event date.';
    if (_start == null || _end == null) {
      return 'Please set the start and end time.';
    }
    if (!_combine(_end!).isAfter(_combine(_start!))) {
      return 'End time must be after start time.';
    }
    if (!full) return null;

    if (_description.text.trim().isEmpty) {
      return 'Please enter a description.';
    }
    if (_category == null) return 'Please choose a category.';
    if (_poster == null) return 'Please upload the event poster.';
    if (_venue.text.trim().isEmpty) return 'Please enter the venue.';

    final limit = int.tryParse(_limit.text.trim());
    if (limit == null || limit <= 0) {
      return 'Participant limit must be more than 0.';
    }
    final registered = widget.existing?.registeredCount ?? 0;
    if (limit < registered) {
      return '$registered students have registered. '
          'Limit cannot be lower than that.';
    }
    if (_isPaid == null) return 'Please choose Free or Paid.';
    if (_isPaid == true) {
      final fee = double.tryParse(_fee.text.trim());
      if (fee == null || fee <= 0) return 'Please enter a valid fee.';
      if (_bankQr == null) return 'Please upload the bank QR for payment.';
    }

    // Points pilihan: sesetengah event perlu daftar tapi tiada MyChamp points
    final pointsText = _points.text.trim();
    if (pointsText.isNotEmpty && (int.tryParse(pointsText) ?? -1) < 0) {
      return 'MyChamp points must be a valid number.';
    }

    if (_checkInOpen == null || _checkInClose == null) {
      return 'Please set check-in open and close time.';
    }
    if (!_combine(_checkInClose!).isAfter(_combine(_checkInOpen!))) {
      return 'Check-in close must be after check-in open.';
    }
    return null;
  }

  EventModel _buildEvent(EventStatus status) {
    final start = _combine(_start!);
    final end = _combine(_end!);
    final paid = _isPaid == true;
    return EventModel(
      id: widget.existing?.id,
      title: _name.text.trim(),
      description: _description.text.trim(),
      category: _category ?? '',
      venue: _venue.text.trim(),
      startAt: start,
      endAt: end,
      checkInOpenAt: _checkInOpen != null ? _combine(_checkInOpen!) : start,
      checkInCloseAt: _checkInClose != null ? _combine(_checkInClose!) : end,
      capacity: int.tryParse(_limit.text.trim()) ?? 0,
      registeredCount: widget.existing?.registeredCount ?? 0,
      points: int.tryParse(_points.text.trim()) ?? 0,
      isPaid: paid,
      fee: paid ? (double.tryParse(_fee.text.trim()) ?? 0) : 0,
      posterBase64: _poster,
      bankQrBase64: paid ? _bankQr : null,
      status: status,
      visibility: _visibility,
      inviteCode: widget.existing?.inviteCode,
      createdBy: widget.existing?.createdBy,
    );
  }

  // ---------- Actions ----------

  Future<void> _saveDraft() async {
    final error = _validate(full: false);
    if (error != null) return _toast(error);
    setState(() => _saving = true);
    try {
      await EventService.instance.save(_buildEvent(EventStatus.draft));
      if (!mounted) return;
      _toast('Draft saved.');
      Navigator.pop(context, true);
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _preview() async {
    FocusScope.of(context).unfocus();
    final error = _validate(full: true);
    if (error != null) return _toast(error);
    final published = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PreviewEventScreen(
          event: _buildEvent(EventStatus.published),
        ),
      ),
    );
    if (published == true && mounted) Navigator.pop(context, true);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];
    final money = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ];
    // Medan pertama yang belum lengkap (null bermaksud semua lengkap)
    final missing = _validate(full: true);
    final draftReady = _validate(full: false) == null;

    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: _isEdit ? 'Edit Event' : 'Create Event',
              centerTitle: false,
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
                children: [
                  FormSection(
                    title: 'Event Information',
                    children: [
                      const FieldLabel('Event Name', required: true),
                      PillTextField(controller: _name),
                      const FieldLabel('Description', required: true),
                      PillTextField(controller: _description, maxLines: 5),
                      const FieldLabel('Category', required: true),
                      PillPicker(
                        value: _category,
                        hint: 'Select category',
                        icon: LucideIcons.chevronDown,
                        onTap: _pickCategory,
                      ),
                      const FieldLabel('Event Poster', required: true),
                      DashedUploadBox(
                        imageBase64: _poster,
                        hint: 'Tap to upload poster',
                        height: _poster == null ? 64 : 180,
                        onTap: () => _pickImage(poster: true),
                        onClear: () => setState(() => _poster = null),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    title: 'Date & Location',
                    children: [
                      const FieldLabel('Event Date', required: true),
                      PillPicker(
                        value: _date == null ? null : Fmt.dateShort(_date!),
                        hint: 'Select date',
                        icon: LucideIcons.chevronDown,
                        onTap: _pickDate,
                      ),
                      _twoColumns(
                        leftLabel: 'Start Time',
                        left: _timeField(_start, (t) => _start = t),
                        rightLabel: 'End Time',
                        right: _timeField(_end, (t) => _end = t),
                      ),
                      const FieldLabel('Venue', required: true),
                      PillTextField(controller: _venue, maxLines: 2),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    title: 'Registration',
                    children: [
                      const FieldLabel('Participant Limit', required: true),
                      PillTextField(
                        controller: _limit,
                        keyboardType: TextInputType.number,
                        inputFormatters: digitsOnly,
                      ),
                      const FieldLabel('Visibility'),
                      _radioOption(
                        label: 'Public (all students can see)',
                        selected: _visibility == EventVisibility.public,
                        onTap: () => setState(
                              () => _visibility = EventVisibility.public,
                        ),
                      ),
                      _radioOption(
                        label: 'Private (invite code only)',
                        selected: _visibility == EventVisibility.private,
                        onTap: () => setState(
                              () => _visibility = EventVisibility.private,
                        ),
                      ),
                      if (_visibility == EventVisibility.private)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 0, 4),
                          child: Text(
                            'Hidden from the event list. An invite code is '
                                'created when you save, so you can share it with '
                                'your target students.',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      const FieldLabel('Payment', required: true),
                      _paymentOption(label: 'Free', value: false),
                      _paymentOption(label: 'Paid', value: true),
                      _twoColumns(
                        // Wajib hanya bila event berbayar
                        isRequired: _isPaid == true,
                        leftLabel: 'Fee',
                        left: PillTextField(
                          controller: _fee,
                          enabled: _isPaid == true,
                          prefixText: 'RM ',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: money,
                        ),
                        rightLabel: 'Bank QR',
                        right: DashedUploadBox(
                          imageBase64: _bankQr,
                          hint: 'Upload QR',
                          height: 56,
                          enabled: _isPaid == true,
                          onTap: () => _pickImage(poster: false),
                          onClear: () => setState(() => _bankQr = null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    title: 'Points & Attendance',
                    children: [
                      const FieldLabel('MyChamp Points'),
                      PillTextField(
                        controller: _points,
                        hint: 'Leave empty if no points',
                        keyboardType: TextInputType.number,
                        inputFormatters: digitsOnly,
                      ),
                      _twoColumns(
                        leftLabel: 'Check-In Open',
                        left: _timeField(_checkInOpen, (t) => _checkInOpen = t),
                        rightLabel: 'Check-In Close',
                        right: _timeField(
                          _checkInClose,
                              (t) => _checkInClose = t,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Column(
                      children: [
                        BlackPillButton(
                          label: 'Preview Event',
                          onPressed: _saving || missing != null ? null : _preview,
                        ),
                        if (missing != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Complete all fields marked * to preview. '
                                  '$missing',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        OutlinePillButton(
                          label: _saving ? 'Saving...' : 'Save Draft',
                          onPressed: _saving || !draftReady ? null : _saveDraft,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeField(TimeOfDay? value, ValueChanged<TimeOfDay> assign) {
    return PillPicker(
      value: value == null ? null : Fmt.timeOfDay(value),
      hint: '--:--',
      icon: LucideIcons.clock,
      onTap: () async {
        final picked = await _pickTime(value);
        if (picked != null) setState(() => assign(picked));
      },
    );
  }

  Widget _twoColumns({
    required String leftLabel,
    required Widget left,
    required String rightLabel,
    required Widget right,
    bool isRequired = true,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [FieldLabel(leftLabel, required: isRequired), left],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [FieldLabel(rightLabel, required: isRequired), right],
          ),
        ),
      ],
    );
  }

  Widget _paymentOption({required String label, required bool value}) {
    return _radioOption(
      label: label,
      selected: _isPaid == value,
      onTap: () => setState(() {
        _isPaid = value;
        if (!value) _fee.clear();
      }),
    );
  }

  Widget _radioOption({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Icon(
              selected ? LucideIcons.circleDot : LucideIcons.circle,
              size: 15,
              color: selected ? AppColors.navy : AppColors.muted,
            ),
            const SizedBox(width: 10),
            Text(label, style: GoogleFonts.inter(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}