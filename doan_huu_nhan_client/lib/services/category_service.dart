import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/category_model.dart';

class CategoryService {
  static const String baseUrl = "https://f066530e7cd4.ngrok-free.app";

  // Fetch all categories
  Future<List<CategoryModel>> fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/categories'),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CategoryModel.fromJson(json)).toList();
      } else {
        print('Failed to fetch categories: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching categories: $e');
      return [];
    }
  }

  // Create new category
  Future<bool> createCategory(String name, String color) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/categories'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({'name': name, 'color': color}),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return data['success'] == true;
      } else {
        print('Failed to create category: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error creating category: $e');
      return false;
    }
  }

  // Update category
  Future<bool> updateCategory(
    String categoryId,
    String name,
    String color,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/categories/$categoryId'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({'name': name, 'color': color}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      } else {
        print('Failed to update category: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error updating category: $e');
      return false;
    }
  }

  // Delete category
  Future<bool> deleteCategory(String categoryId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/categories/$categoryId'),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      } else {
        print('Failed to delete category: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Error deleting category: $e');
      return false;
    }
  }
}
