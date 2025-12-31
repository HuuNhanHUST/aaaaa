import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/event_service.dart';
import '../services/user_service.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../utils/holiday_helper.dart';
import 'add_event_screen.dart';
import 'edit_event_screen.dart';
import 'search_event_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const HomeScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _eventService = EventService();
  final _userService = UserService();

  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  Map<DateTime, List<EventModel>> _events = {};
  bool _isLoading = false;

  // For admin/manager dropdown
  List<User> _allUsers = [];
  String? _selectedUserId;
  String _selectedUserName = 'My Calendar';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Load users for admin/manager dropdown
    if (widget.user['role'] == 'admin' || widget.user['role'] == 'manager') {
      final users = await _userService.fetchUsers();
      setState(() => _allUsers = users);
    }
    await _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
    });

    final events = await _eventService.fetchEvents(
      userId: widget.user['_id'],
      role: widget.user['role'],
      targetUserId: _selectedUserId,
    );

    // Group events by date
    Map<DateTime, List<EventModel>> groupedEvents = {};
    for (var event in events) {
      final dateKey = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );

      if (groupedEvents[dateKey] == null) {
        groupedEvents[dateKey] = [];
      }
      groupedEvents[dateKey]!.add(event);
    }

    setState(() {
      _events = groupedEvents;
      _isLoading = false;
    });
  }

  Future<void> _toggleTaskCompletion(EventModel event) async {
    final success = await _eventService.toggleTaskCompletion(
      event.id,
      !event.isCompleted,
      widget.user['_id'],
      widget.user['role'],
    );

    if (success) {
      await _loadEvents();
    }
  }

  void _onUserSelected(String? userId, String userName) {
    setState(() {
      _selectedUserId = userId;
      _selectedUserName = userName;
    });
    _loadEvents();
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

  List<EventModel> _getEventsForDay(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    return _events[dateKey] ?? [];
  }

  Future<void> _deleteEvent(EventModel event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete Event',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete "${event.title}"?',
          style: GoogleFonts.roboto(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.roboto()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: GoogleFonts.roboto(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _eventService.deleteEvent(
        event.id,
        widget.user['_id'],
        widget.user['role'],
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Event deleted successfully',
              style: GoogleFonts.roboto(),
            ),
            backgroundColor: Colors.green,
          ),
        );
        await _loadEvents();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to delete event',
              style: GoogleFonts.roboto(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  bool _canDeleteEvent(EventModel event) {
    // Admin can delete any event
    if (widget.user['role'] == 'admin') return true;
    // User can only delete their own events
    if (widget.user['role'] == 'user' &&
        event.createdBy == widget.user['_id']) {
      return true;
    }
    return false;
  }

  Color _parseColor(String colorString) {
    try {
      // Remove '0x' prefix if present and parse
      final hexColor = colorString.replaceAll('0x', '').replaceAll('0X', '');
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return Colors.blue; // default color
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _getRoleColor();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: roleColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calendar',
              style: GoogleFonts.roboto(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            if (widget.user['role'] == 'admin' ||
                widget.user['role'] == 'manager')
              Text(
                _selectedUserName,
                style: GoogleFonts.roboto(fontSize: 12, color: Colors.white70),
              ),
          ],
        ),
        actions: [
          if (widget.user['role'] == 'admin' ||
              widget.user['role'] == 'manager')
            PopupMenuButton<String>(
              icon: const Icon(Icons.people, color: Colors.white),
              tooltip: 'View Calendar',
              onSelected: (value) {
                if (value == 'my_calendar') {
                  _onUserSelected(null, 'My Calendar');
                } else {
                  final user = _allUsers.firstWhere((u) => u.id == value);
                  _onUserSelected(user.id, user.username);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'my_calendar',
                  child: Row(
                    children: [
                      Icon(Icons.person, color: roleColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'My Calendar',
                        style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                ..._allUsers.map(
                  (user) => PopupMenuItem(
                    value: user.id,
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, size: 20),
                        const SizedBox(width: 8),
                        Text(user.username, style: GoogleFonts.roboto()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchEventScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadEvents,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              calendarFormat: CalendarFormat.month,
              eventLoader: _getEventsForDay,
              holidayPredicate: (day) =>
                  HolidayHelper.getHolidayName(day) != null,
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });

                // Check if selected day is a holiday
                final holidayName = HolidayHelper.getHolidayName(selectedDay);
                if (holidayName != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Hôm nay là: $holidayName',
                        style: GoogleFonts.roboto(fontWeight: FontWeight.w500),
                      ),
                      backgroundColor: Colors.red[600],
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              calendarStyle: CalendarStyle(
                selectedDecoration: BoxDecoration(
                  color: roleColor,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: roleColor.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: roleColor,
                  shape: BoxShape.circle,
                ),
                markersMaxCount: 1,
                holidayTextStyle: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
                holidayDecoration: BoxDecoration(
                  border: Border.fromBorderSide(
                    BorderSide(color: Colors.red, width: 1.5),
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: GoogleFonts.roboto(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Events for ${DateFormat('MMM dd, yyyy').format(_selectedDay)}',
              style: GoogleFonts.roboto(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _getEventsForDay(_selectedDay).isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_available,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No events for this day',
                          style: GoogleFonts.roboto(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _getEventsForDay(_selectedDay).length,
                    itemBuilder: (context, index) {
                      final event = _getEventsForDay(_selectedDay)[index];
                      final canDelete = _canDeleteEvent(event);
                      final isTask = event.type == 'task';
                      final isCompleted = event.isCompleted;
                      final textColor = isCompleted
                          ? Colors.grey[500]
                          : Colors.grey[800];
                      final textDecoration = isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _parseColor(
                              event.categoryColor,
                            ).withOpacity(0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EditEventScreen(event: event),
                              ),
                            );
                            if (result == true) {
                              _loadEvents();
                            }
                          },
                          leading: isTask
                              ? Checkbox(
                                  value: isCompleted,
                                  onChanged: (value) =>
                                      _toggleTaskCompletion(event),
                                  activeColor: _parseColor(event.categoryColor),
                                )
                              : Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _parseColor(
                                      event.categoryColor,
                                    ).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.event,
                                    color: _parseColor(event.categoryColor),
                                  ),
                                ),
                          title: Text(
                            event.title,
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.roboto(
                                    fontSize: 13,
                                    color: isCompleted
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    decoration: textDecoration,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 14,
                                    color: isCompleted
                                        ? Colors.grey[400]
                                        : Colors.grey[500],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${DateFormat('HH:mm').format(event.startTime)} - ${DateFormat('HH:mm').format(event.endTime)}',
                                    style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      color: isCompleted
                                          ? Colors.grey[400]
                                          : Colors.grey[500],
                                      decoration: textDecoration,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: canDelete
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _deleteEvent(event),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEventScreen()),
          );
          if (result == true) {
            _loadEvents();
          }
        },
        backgroundColor: roleColor,
        label: Text(
          'Add Event',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
