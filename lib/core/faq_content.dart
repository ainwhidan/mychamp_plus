import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Kandungan FAQ MyChamp+. Disimpan dalam kod kerana setiap jawapan terikat
/// dengan cara app berfungsi. Bila ciri berubah, FAQ dikemas kini bersama.
class FaqItem {
  final String question;
  final String answer;
  const FaqItem(this.question, this.answer);
}

class FaqSection {
  final String title;
  final IconData icon;
  final List<FaqItem> items;
  const FaqSection(this.title, this.icon, this.items);
}

/// Maklumat pejabat yang menguruskan MyChamp+ (Contact Us).
/// TUKAR semua nilai di bawah kepada maklumat sebenar pejabat HEP.
class SupportContact {
  SupportContact._();

  static const String office =
      'Student Activities Unit\nStudent Affairs Division (HEP), UPSI';

  /// Nombor untuk paparan.
  static const String phoneDisplay = '05-450 7026 | 7095 | 7066';

  /// Nombor untuk dail (tanpa ruang dan sengkang).
  static const String phoneDial = '054507026';

  static const String email = 'jhepa@upsi.edu.my';

  /// Link laman web pejabat. Mesti bermula dengan https://
  static const String website = 'https://hep.upsi.edu.my/';

  static const String hours = 'Monday to Friday, 8:00 AM to 5:00 PM';
}

const List<FaqSection> studentFaq = [
  FaqSection('Account', LucideIcons.user, [
    FaqItem(
      'How do I sign in?',
      'Tap Login as Student, then Login with Google using your UPSI student '
          'account (@siswa.upsi.edu.my). Personal Gmail accounts are not '
          'accepted.',
    ),
    FaqItem(
      'Why can\'t I edit my name or profile photo?',
      'Your name and photo come from your UPSI Google account, so they always '
          'match your official record. To change them, update your Google '
          'account, then sign out and sign in again.',
    ),
  ]),
  FaqSection('Events and Registration', LucideIcons.calendarDays, [
    FaqItem(
      'How do I find events?',
      'Open the Events tab to browse and search all published public events. '
          'Tap an event to see the details and register.',
    ),
    FaqItem(
      'What is a private event and how do I join one?',
      'Private events do not appear in the Events list. Ask the organiser for '
          'the 6 character invite code, then tap Join with Code and enter it.',
    ),
    FaqItem(
      'How do I register for a free event?',
      'Open the event and tap Register. Your slot is confirmed immediately and '
          'the event appears in My Participations.',
    ),
    FaqItem(
      'How do I register for a paid event?',
      'Scan the bank QR shown in the event, make the payment, then upload your '
          'receipt. Your registration stays Pending until it is verified.',
    ),
    FaqItem(
      'How do I know if my payment is approved?',
      'You will get a notification in the bell and an email. You can also '
          'check the status any time in Payment Records.',
    ),
    FaqItem(
      'My payment was rejected. What now?',
      'The receipt could not be verified. If slots are still available, open '
          'the event and tap Register Again with a valid receipt.',
    ),
    FaqItem(
      'Why can\'t I register for an event?',
      'The event may be full, your registration may have been revoked, or '
          'your account may be suspended. The message on the event page tells '
          'you the reason.',
    ),
    FaqItem(
      'How do I cancel my registration?',
      'In FAQ & Help, tap Request Cancellation, choose the event and '
          'give a reason. Once it is approved, your slot is released to other '
          'students. After a cancellation you cannot register for the same '
          'event again.',
    ),
    FaqItem(
      'Will I get a refund if I cancel a paid event?',
      'When you request a cancellation for a paid event, enter the bank '
      'account details that should receive the refund. Refunds are. Refunds are '
    'subject to approval by the Student Affairs Division. Once the '
    'transfer is done, you will be notified and the request shows '
        'Refunded.',
    ),
  ]),
  FaqSection('Check-in and Points', LucideIcons.scanLine, [
    FaqItem(
      'How do I check in at an event?',
      'On the event day, open the Check-In tab and tap Scan QR during the '
          'check-in time, then scan the QR shown at the venue. Your MyChamp '
          'points are added straight away.',
    ),
    FaqItem(
      'Why is the Check-In button disabled?',
      'Check-in only opens during the time set for the event. Before it opens '
          'the button is disabled, and after it closes you can no longer check '
          'in.',
    ),
    FaqItem(
      'I attended but could not check in. Can I still get my points?',
      'Contact the MyChamp+ office as soon as possible. Once your attendance '
          'is confirmed, the points can be added to your record.',
    ),
    FaqItem(
      'Where can I see my points?',
      'Open MyChamp Points from the menu to see your total, your progress '
          'towards the graduation target, the events you earned points from '
          'and any adjustments made to your record.',
    ),
    FaqItem(
      'What does "Check-in revoked" or "Registration revoked" mean?',
      'Your check-in or registration was cancelled, for example because of '
          'proxy attendance. Any points from that event are deducted, and the '
          'reason is shown in your notification and email.',
    ),
    FaqItem(
      'What does it mean if my account is suspended?',
      'You cannot register for new events until the suspension is lifted. You '
          'can still sign in and view your records, and your points are kept.',
    ),
  ]),
  FaqSection('Notifications', LucideIcons.bell, [
    FaqItem(
      'When will I get reminders?',
      'For events you registered for, you get a reminder 12 hours before, '
          'when the event starts and when check-in opens. You can turn each one '
          'off in Settings.',
    ),
    FaqItem(
      'I am not getting any reminders.',
      'Make sure notifications are allowed for MyChamp+. Open Settings, check '
          'the Notifications status and tap it to turn it on in your phone '
          'settings.',
    ),
    FaqItem(
      'I did not receive an email from MyChamp+.',
      'Check the spam or junk folder in your UPSI student email. Emails are '
          'sent for payment results, revocations and account status changes.',
    ),
  ]),
  FaqSection('Privacy', LucideIcons.shieldCheck, [
    FaqItem(
      'What data does MyChamp+ store about me?',
      'Your name, student email, matric number, profile photo, event '
          'registrations, payment receipts, check-in times and points. Only you '
          'and the MyChamp+ admins can see it.',
    ),
  ]),
];

const List<FaqSection> adminFaq = [
  FaqSection('Account', LucideIcons.user, [
    FaqItem(
      'How do I sign in?',
      'Tap Login as Admin and enter your Admin ID and password.',
    ),
    FaqItem(
      'How do I change my password?',
      'Go to Profile, tap Change Password and enter your current password '
          'followed by the new one (at least 8 characters with letters and '
          'numbers).',
    ),
  ]),
  FaqSection('Events', LucideIcons.calendarDays, [
    FaqItem(
      'What is the difference between Draft and Published?',
      'Draft events are only visible to admins, so you can prepare them first. '
          'Students can see and register only after you publish.',
    ),
    FaqItem(
      'What is the difference between Public and Private events?',
      'Public events appear in the student Events list. Private events are '
          'hidden and need a 6 character invite code, which you can share from '
          'Event Details.',
    ),
    FaqItem(
      'Can I edit or delete an event?',
      'Yes. Open the event and tap the menu at the top right, then choose Edit '
          'Event or Delete Event.',
    ),
    FaqItem(
      'How does the participant limit work?',
      'Each registration takes one slot. When all slots are taken, '
          'registration closes automatically. Rejected or revoked registrations '
          'give the slot back.',
    ),
  ]),
  FaqSection('Payments', LucideIcons.wallet, [
    FaqItem(
      'How do I verify payments?',
      'Open Manage Payment, check the receipt, then change the status to '
          'Approved or Rejected. The student is notified by bell and email '
          'straight away.',
    ),
    FaqItem(
      'What happens when I reject a payment?',
      'The slot is released and the student can register again with a valid '
          'receipt while slots are still available.',
    ),
  ]),
  FaqSection('Check-in and Attendance', LucideIcons.scanLine, [
    FaqItem(
      'How do I set up check-in?',
      'Open the event and tap MyChamp Point to show the check-in QR. You can '
          'display it full screen at the venue or save it to Photos to print.',
    ),
    FaqItem(
      'What does Generate New QR do?',
      'It replaces the QR with a new one, and the old QR stops working. Use it '
          'if the QR has been shared outside the venue.',
    ),
    FaqItem(
      'When can students check in?',
      'Only between the check-in open and close times you set for the event. '
          'Scans outside that window are rejected.',
    ),
    FaqItem(
      'How do I see who attended?',
      'Open the event and tap Participants. Students are grouped as Present, '
          'Not Yet and Absent.',
    ),
  ]),
  FaqSection('Student Records', LucideIcons.users, [
    FaqItem(
      'What is the difference between Revoke Participation and Revoke '
          'Registration?',
      'Revoke Participation removes a check-in and deducts its points, but the '
          'registration stays. Revoke Registration cancels the registration, '
          'returns the slot to the event and deducts points if the student had '
          'checked in. Neither can be undone.',
    ),
    FaqItem(
      'How do I handle a cancellation request?',
      'Open Profile and then Cancellation Requests, or tap the request in the '
          'bell. Review the reason, then approve it to revoke the registration '
          'and release the slot, or decline it with a note. For paid events, '
          'transfer the refund using the student\'s bank QR, then tap Mark as '
          'Refunded in the Approved tab. The QR is deleted after that.',
    ),
    FaqItem(
      'When should I suspend a student?',
      'For repeated misconduct such as proxy attendance or fake receipts. A '
          'suspended student cannot register for new events but keeps their '
          'records. You can lift the suspension at any time from the same menu.',
    ),
    FaqItem(
      'When should I use Adjust Points?',
      'Only to correct a record, for example when a student attended but could '
          'not check in. Every adjustment needs a reason and is shown to the '
          'student.',
    ),
    FaqItem(
      'Why is there no option to delete a student?',
      'Deleting a student would remove official co-curricular records and '
          'break payment and attendance history. The student could also sign in '
          'again with a fresh account. Suspension is used instead.',
    ),
    FaqItem(
        'How do I change the MyChamp graduation target?',
        'Go to Settings, open MyChamp Points and update Graduation Target. '
            'Students see their progress towards it, and Manage Students uses '
            'it in the filters.',
    ),
  ]),
  FaqSection('Notifications', LucideIcons.bell, [
    FaqItem(
      'What do the badges on the dashboard mean?',
      'They show items that need your attention, such as pending payments, '
          'events happening today and new cancellation requests. The bell shows '
          'new registrations and other updates.',
    ),
    FaqItem(
      'Students say they did not get an email.',
      'Ask them to check their spam folder first. Emails are only sent to UPSI '
          'student addresses and only once for each status change.',
    ),
  ]),
];