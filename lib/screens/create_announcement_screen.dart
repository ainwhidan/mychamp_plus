import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/announcement_model.dart';
import '../services/announcement_service.dart';
import '../services/event_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';

/// Admin: cipta atau edit announcement.
class CreateAnnouncementScreen extends StatefulWidget {
  final AnnouncementModel? existing;
  const CreateAnnouncementScreen({super.key, this.existing});

  @override
  State<CreateAnnouncementScreen> createState() =>
      _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _link = TextEditingController();

  String? _poster;
  bool _hasSchedule = false;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  bool _pinned = false;
  bool _saving = false;

  bool get _isEdit => widget.existing?.id != null;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description, _venue, _link]) {
      c.addListener(_refresh);
    }
    final a = widget.existing;
    if (a == null) return;
    _title.text = a.title;
    _description.text = a.description;
    _venue.text = a.venue ?? '';
    _link.text = a.link ?? '';
    _poster = a.posterBase64;
    _pinned = a.pinned;
    if (a.startAt != null) {
      _hasSchedule = true;
      _date = DateTime(a.startAt!.year, a.startAt!.month, a.startAt!.day);
      _start = TimeOfDay.fromDateTime(a.startAt!);
      if (a.endAt != null) _end = TimeOfDay.fromDateTime(a.endAt!);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _link.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  DateTime _combine(TimeOfDay t) =>
      DateTime(_date!.year, _date!.month, _date!.day, t.hour, t.minute);

  /// Medan pertama yang belum lengkap. null bermaksud boleh disimpan.
  String? _validate() {
    if (_title.text.trim().isEmpty) return 'Please enter the title.';
    if (_description.text.trim().isEmpty) {
      return 'Please enter a description.';
    }
    final link = _link.text.trim();
    if (link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri == null ||
          !(uri.scheme == 'http' || uri.scheme == 'https') ||
          uri.host.isEmpty) {
        return 'Link must start with https://';
      }
    }
    if (_hasSchedule) {
      if (_date == null) return 'Please choose the date.';
      if (_start == null) return 'Please set the start time.';
      if (_end != null && !_combine(_end!).isAfter(_combine(_start!))) {
        return 'End time must be after start time.';
      }
    }
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickPoster() async {
    try {
      final data = await EventService.instance.pickImageBase64(
        maxWidth: 1200,
        quality: 75,
      );
      if (data != null) setState(() => _poster = data);
    } on EventException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Could not open photos. Please allow photo access.');
    }
  }

  Future<void> _save({required bool publish}) async {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) return _toast(error);

    setState(() => _saving = true);
    try {
      await AnnouncementService.instance.save(
        AnnouncementModel(
          id: widget.existing?.id,
          title: _title.text,
          description: _description.text,
          posterBase64: _poster,
          startAt: _hasSchedule ? _combine(_start!) : null,
          endAt: _hasSchedule && _end != null ? _combine(_end!) : null,
          venue: _hasSchedule ? _venue.text : null,
          link: _link.text,
          pinned: _pinned,
        ),
        publish: publish,
        wasPublished: widget.existing?.isPublished ?? false,
      );
      if (!mounted) return;
      _toast(publish ? 'Announcement published.' : 'Draft saved.');
      Navigator.pop(context);
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final missing = _validate();
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: _isEdit ? 'Edit Announcement' : 'Create Announcement',
              centerTitle: false,
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
                children: [
                  FormSection(
                    title: 'Announcement',
                    children: [
                      const FieldLabel('Title', required: true),
                      PillTextField(controller: _title),
                      const FieldLabel('Description', required: true),
                      PillTextField(controller: _description, maxLines: 6),
                      const FieldLabel('Poster'),
                      DashedUploadBox(
                        imageBase64: _poster,
                        hint: 'Tap to upload poster (optional)',
                        height: _poster == null ? 64 : 180,
                        onTap: _pickPoster,
                        onClear: () => setState(() => _poster = null),
                      ),
                      const FieldLabel('Link'),
                      PillTextField(
                        controller: _link,
                        hint: 'https:// (optional)',
                        keyboardType: TextInputType.url,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    title: 'Date & Venue',
                    children: [
                      _switchRow(
                        'This announcement has a date',
                        'For open events such as talks or exhibitions',
                        _hasSchedule,
                            (v) => setState(() => _hasSchedule = v),
                      ),
                      if (_hasSchedule) ...[
                        const FieldLabel('Date', required: true),
                        PillPicker(
                          value: _date == null ? null : Fmt.dateShort(_date!),
                          hint: 'Select date',
                          icon: LucideIcons.chevronDown,
                          onTap: _pickDate,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const FieldLabel(
                                    'Start Time',
                                    required: true,
                                  ),
                                  PillPicker(
                                    value: _start?.format(context),
                                    hint: 'Start',
                                    icon: LucideIcons.clock,
                                    onTap: () => _pickTime(true),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const FieldLabel('End Time'),
                                  PillPicker(
                                    value: _end?.format(context),
                                    hint: 'End',
                                    icon: LucideIcons.clock,
                                    onTap: () => _pickTime(false),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const FieldLabel('Venue'),
                        PillTextField(controller: _venue, maxLines: 2),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    title: 'Display',
                    children: [
                      _switchRow(
                        'Pin to top',
                        'Pinned announcements appear first for students',
                        _pinned,
                            (v) => setState(() => _pinned = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Column(
                      children: [
                        BlackPillButton(
                          label: 'Publish',
                          loading: _saving,
                          onPressed: missing == null
                              ? () => _save(publish: true)
                              : null,
                        ),
                        if (missing != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Complete all fields marked * to publish. '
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
                          onPressed: _saving || _title.text.trim().isEmpty
                              ? null
                              : () => _save(publish: false),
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

  Widget _switchRow(
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool> onChanged,
      ) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.navy,
            inactiveTrackColor: Colors.white,
          ),
        ],
      ),
    );
  }
}