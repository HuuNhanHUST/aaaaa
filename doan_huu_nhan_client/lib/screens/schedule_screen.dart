import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/event_service.dart';
import '../models/event_model.dart';
import 'edit_event_screen.dart';

class ScheduleScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const ScheduleScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _eventService = EventService();
  List<EventModel> _allEvents = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);

    final events = await _eventService.fetchEvents(
      userId: widget.user['_id'],
      role: widget.user['role'],
    );

    // Sort by startTime
    events.sort((a, b) => a.startTime.compareTo(b.startTime));

    setState(() {
      _allEvents = events;
      _isLoading = false;
    });
  }

  String _getDateGroupLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final eventDate = DateTime(date.year, date.month, date.day);

    if (eventDate == today) {
      return 'Today';
    } else if (eventDate == tomorrow) {
      return 'Tomorrow';
    } else if (eventDate.isBefore(today.add(const Duration(days: 7)))) {
      return DateFormat('EEEE, MMM dd').format(date);
    } else {
      return DateFormat('EEEE, MMM dd').format(date);
    }
  }

  Map<String, List<EventModel>> _groupEventsByDate() {
    Map<String, List<EventModel>> grouped = {};

    for (var event in _allEvents) {
      final dateKey = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      ).toIso8601String();

      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(event);
    }

    return grouped;
  }

  Future<void> _toggleTaskCompletion(EventModel event) async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr == null) return;

    final user = json.decode(userStr);
    final success = await _eventService.toggleTaskCompletion(
      event.id,
      !event.isCompleted,
      user['_id'],
      user['role'],
    );

    if (success) {
      await _loadEvents();
    }
  }

  Color _parseColor(String colorString) {
    try {
      final hexColor = colorString.replaceAll('0x', '').replaceAll('0X', '');
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.blue;
    }
  }

  Color _getRoleColor() {
    switch (widget.user['role']) {
      case 'admin':
        return const Color(0xFF0D47A1);
      case 'manager':
        return const Color(0xFFE65100);
      default:
        return const Color(0xFF1976D2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _getRoleColor();
    final groupedEvents = _groupEventsByDate();
    final sortedDates = groupedEvents.keys.toList()
      ..sort((a, b) => DateTime.parse(a).compareTo(DateTime.parse(b)));

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: roleColor,
        title: Text(
          'Schedule',
          style: GoogleFonts.roboto(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadEvents,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _allEvents.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No events scheduled',
                    style: GoogleFonts.roboto(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: sortedDates.length,
              itemBuilder: (context, index) {
                final dateKey = sortedDates[index];
                final date = DateTime.parse(dateKey);
                final events = groupedEvents[dateKey]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Header
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        _getDateGroupLabel(date),
                        style: GoogleFonts.roboto(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: roleColor,
                        ),
                      ),
                    ),

                    // Events for this date
                    ...events.map((event) => _buildEventCard(event)),

                    const SizedBox(height: 8),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildEventCard(EventModel event) {
    final isTask = event.type == 'task';
    final isCompleted = event.isCompleted;
    final textColor = isCompleted ? Colors.grey[500] : Colors.grey[800];
    final textDecoration = isCompleted
        ? TextDecoration.lineThrough
        : TextDecoration.none;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: _parseColor(event.categoryColor), width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EditEventScreen(event: event)),
          );
          if (result == true) {
            _loadEvents();
          }
        },
        leading: isTask
            ? Checkbox(
                value: isCompleted,
                onChanged: (value) => _toggleTaskCompletion(event),
                activeColor: _parseColor(event.categoryColor),
              )
            : Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: _parseColor(event.categoryColor),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
        title: Text(
          event.title,
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: textColor,
            decoration: textDecoration,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                event.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  color: isCompleted ? Colors.grey[400] : Colors.grey[600],
                  decoration: textDecoration,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: isCompleted ? Colors.grey[400] : Colors.grey[500],
                ),
                const SizedBox(width: 4),
                Text(
                  '${DateFormat('HH:mm').format(event.startTime)} - ${DateFormat('HH:mm').format(event.endTime)}',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: isCompleted ? Colors.grey[400] : Colors.grey[500],
                    decoration: textDecoration,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
      ),
    );
  }
}
