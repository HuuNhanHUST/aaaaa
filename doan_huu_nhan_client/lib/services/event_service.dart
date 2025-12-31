import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/event_model.dart';

class EventService {
  static const String baseUrl = "https://f066530e7cd4.ngrok-free.app";

  // Fetch events
  Future<List<EventModel>> fetchEvents({
    required String userId,
    required String role,
    String? targetUserId,
  }) async {
    try {
      String url = '$baseUrl/api/events?currentUserId=$userId&role=$role';
      if (targetUserId != null) {
        url += '&targetUserId=$targetUserId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => EventModel.fromJson(json)).toList();
      } else {
        print('Failed to fetch events: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching events: $e');
      return [];
    }
  }

  // Delete event
  Future<bool> deleteEvent(String eventId, String userId, String role) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({'requestUserId': userId, 'requestRole': role}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      } else {
        print('Failed to delete event: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error deleting event: $e');
      return false;
    }
  }

  // Create event
  Future<Map<String, dynamic>> createEvent(
    String title,
    String description,
    DateTime startTime,
    DateTime endTime,
    String userId, {
    String type = 'event',
    bool isCompleted = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/events'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({
          'title': title,
          'description': description,
          'startTime': startTime.toIso8601String(),
          'endTime': endTime.toIso8601String(),
          'createdBy': userId,
          'categoryId': '676ecb1cd9f0f92db15b64ce', // Default category ID
          'type': type,
          'isCompleted': isCompleted,
        }),
      );

      return {
        'success': response.statusCode == 201 || response.statusCode == 200,
        'statusCode': response.statusCode,
        'data': response.statusCode == 201 || response.statusCode == 200
            ? json.decode(response.body)
            : null,
      };
    } catch (e) {
      print('Error creating event: $e');
      return {'success': false, 'statusCode': 500};
    }
  }

  // Update event
  Future<Map<String, dynamic>> updateEvent(
    String eventId,
    String title,
    String description,
    DateTime startTime,
    DateTime endTime,
    String userId,
    String role,
    bool isVisible, {
    String? type,
    bool? isCompleted,
  }) async {
    try {
      final body = {
        'requestUserId': userId,
        'requestRole': role,
        'title': title,
        'description': description,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'isVisible': isVisible,
      };

      if (type != null) body['type'] = type;
      if (isCompleted != null) body['isCompleted'] = isCompleted;

      final response = await http.put(
        Uri.parse('$baseUrl/api/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode(body),
      );

      return {
        'success': response.statusCode == 200,
        'statusCode': response.statusCode,
        'data': response.statusCode == 200 ? json.decode(response.body) : null,
      };
    } catch (e) {
      print('Error updating event: $e');
      return {'success': false, 'statusCode': 500};
    }
  }

  // Search events
  Future<List<EventModel>> searchEvents({
    required String query,
    required String userId,
    required String role,
  }) async {
    try {
      final url =
          '$baseUrl/api/events/search?q=${Uri.encodeComponent(query)}&userId=$userId&role=$role';

      final response = await http.get(
        Uri.parse(url),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> events = data['events'] ?? [];
        return events.map((json) => EventModel.fromJson(json)).toList();
      } else {
        print('Failed to search events: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error searching events: $e');
      return [];
    }
  }

  // Toggle task completion
  Future<bool> toggleTaskCompletion(
    String eventId,
    bool isCompleted,
    String userId,
    String role,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/events/$eventId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({
          'requestUserId': userId,
          'requestRole': role,
          'isCompleted': isCompleted,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error toggling task completion: $e');
      return false;
    }
  }
}
