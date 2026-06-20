import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService {
 // Use your computer's IP address for physical devices
  // Use 10.0.2.2 for Android Emulator, localhost for iOS Simulator
  // static const String baseUrl = 'http://172.16.4.62:8000/api';

  // Production server
  static const String baseUrl = 'https://quickfuelloan.online/api';

  // Request timeout duration (60 seconds for slower connections)
  static const Duration requestTimeout = Duration(seconds: 60);

  /// Helper to extract list from paginated or direct array response
  static List<dynamic> _extractList(dynamic decoded) {
    // Handle paginated response
    if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
      final data = decoded['data'];
      if (data is List) {
        return data;
      }
      return [];
    }
    // Handle direct array response
    if (decoded is List) {
      return decoded;
    }
    // Handle empty or null response
    if (decoded == null) {
      return [];
    }
    // If it's a map but not paginated, return empty (shouldn't happen)
    return [];
  }

  /// Helper to add timeout to HTTP requests
  static Future<http.Response> _requestWithTimeout(
    Future<http.Response> Function() request,
  ) async {
    return await request().timeout(
      requestTimeout,
      onTimeout: () {
        throw Exception('Request timeout: Server took too long to respond');
      },
    );
  }

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final url = Uri.parse('$baseUrl/login');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'email': email.trim().toLowerCase(),
            'password': password,
          }),
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      final message = _errorMessageFromResponse(response, 'Login failed');
      if (kDebugMode) {
        debugPrint(
          'Login failed [${response.statusCode}] $url: ${response.body}',
        );
      }
      throw Exception('HTTP ${response.statusCode}: $message');
    } catch (e) {
      // Only treat "real" network/format issues as connection errors.
      if (e is http.ClientException) {
        throw Exception('Failed to connect to server');
      }

      rethrow;
    }
  }

  static String _errorMessageFromResponse(
    http.Response response,
    String fallback,
  ) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.isNotEmpty) {
          return message;
        }

        final errors = decoded['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            return firstError.first.toString();
          }
          return firstError.toString();
        }
      }
    } catch (_) {
      // Non-JSON response; include a short preview when possible.
    }

    final body = response.body.trim();
    if (body.isNotEmpty) {
      return body.length > 160 ? '${body.substring(0, 160)}...' : body;
    }

    return fallback;
  }

  static Future<Map<String, dynamic>> getDashboardStats(String token) async {
    final url = Uri.parse('$baseUrl/dashboard/stats');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch dashboard stats');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getLoans(String token) async {
    final url = Uri.parse('$baseUrl/loans?sort_by=updated_at&per_page=200');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch loans';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getBikes(String token) async {
    final url = Uri.parse('$baseUrl/bikes');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch bikes';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getStages(String token) async {
    final url = Uri.parse('$baseUrl/stages');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch stages';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getGuarantors(String token) async {
    final url = Uri.parse('$baseUrl/guarantors');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch guarantors';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteGuarantor(String token, int guarantorId) async {
    final url = Uri.parse('$baseUrl/guarantors/$guarantorId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete guarantor';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createGuarantor(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/guarantors');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to create guarantor';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateGuarantor(
    String token,
    int guarantorId,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/guarantors/$guarantorId');
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update guarantor';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteStage(String token, int stageId) async {
    final url = Uri.parse('$baseUrl/stages/$stageId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete stage';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteFuelStation(String token, int stationId) async {
    final url = Uri.parse('$baseUrl/fuel-stations/$stationId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete fuel station';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteBike(String token, int bikeId) async {
    final url = Uri.parse('$baseUrl/bikes/$bikeId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete bike';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteLoan(String token, int loanId) async {
    final url = Uri.parse('$baseUrl/loans/$loanId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete loan';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteRider(String token, int riderId) async {
    final url = Uri.parse('$baseUrl/riders/$riderId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete rider';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createRider(
    String token,
    Map<String, dynamic> data, {
    dynamic profileImage, // File object (from dart:io)
  }) async {
    final url = Uri.parse('$baseUrl/riders');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    // Add fields
    data.forEach((key, value) {
      if (key == 'guarantor' && value is Map) {
        // Flatten nested guarantor object
        value.forEach((gKey, gValue) {
          if (gValue != null) {
            request.fields['guarantor[$gKey]'] = gValue.toString();
          }
        });
      } else if (value != null) {
        request.fields[key] = value.toString();
      }
    });

    // Add file
    if (profileImage != null) {
      // Assuming profileImage is of type File (from dart:io) or XFile
      // We'll read it as bytes or use fromPath
      // Import dart:io at top if not present, but for now we assume path exists
      try {
        // If it's XFile (image_picker)
        if (profileImage.runtimeType.toString().contains('XFile')) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'profile_photo',
              profileImage.path,
            ),
          );
        } else {
          // Fallback if it's dart:io File
          request.files.add(
            await http.MultipartFile.fromPath(
              'profile_photo',
              profileImage.path,
            ),
          );
        }
      } catch (e) {
        // Ignore file error
      }
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to register rider';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'];
              if (errors is Map) {
                final firstError = errors.values.first;
                if (firstError is List && firstError.isNotEmpty) {
                  message = firstError.first.toString();
                }
              }
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
            }
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> getRiderDetails(
    String token,
    int riderId,
  ) async {
    final url = Uri.parse('$baseUrl/riders/$riderId');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to fetch rider details';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getAvailableBikes(
    String token, {
    int? riderId,
  }) async {
    // Return bikes compatible with this rider (unassigned + current assignment)
    final query = riderId != null
        ? '?available_for_rider=$riderId'
        : '?available_for_rider=new';
    final url = Uri.parse('$baseUrl/bikes$query');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        throw Exception('Failed to fetch available bikes');
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateRider(
    String token,
    int riderId,
    Map<String, dynamic> data, {
    dynamic profileImage,
  }) async {
    // Laravel Multipart PUT issue workaround: Use POST with _method=PUT
    final url = Uri.parse('$baseUrl/riders/$riderId');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['_method'] = 'PUT';

    // Add fields
    data.forEach((key, value) {
      if (key == 'guarantor' && value is Map) {
        value.forEach((gKey, gValue) {
          if (gValue != null) {
            request.fields['guarantor[$gKey]'] = gValue.toString();
          }
        });
      } else if (value != null) {
        request.fields[key] = value.toString();
      }
    });

    // Add file
    if (profileImage != null) {
      try {
        if (profileImage.runtimeType.toString().contains('XFile')) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'profile_photo',
              profileImage.path,
            ),
          );
        } else {
          request.files.add(
            await http.MultipartFile.fromPath(
              'profile_photo',
              profileImage.path,
            ),
          );
        }
      } catch (e) {
        // Ignore file error
      }
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update rider';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'];
              if (errors is Map) {
                final firstError = errors.values.first;
                if (firstError is List && firstError.isNotEmpty) {
                  message = firstError.first.toString();
                }
              }
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
            }
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> getUser(String token) async {
    final url = Uri.parse('$baseUrl/me');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }

        throw Exception('Invalid user response');
      } else {
        throw Exception('Failed to fetch user');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getRiders(String token) async {
    final url = Uri.parse('$baseUrl/riders');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch riders';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> requestLoan(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/loans');
    try {
      if (kDebugMode) print('POST $url — body: ${jsonEncode(data)}');
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data),
        ),
      );

      if (kDebugMode)
        print('Loan response [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Loan request failed';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'] as Map;
              // Get ALL validation errors joined together
              final allErrors = errors.entries
                  .map((e) {
                    final val = e.value;
                    return '${e.key}: ${val is List ? val.join(', ') : val}';
                  })
                  .join('\n');
              message = allErrors;
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
              // Also append errors if present alongside message
              if (errorBody.containsKey('errors')) {
                final errors = errorBody['errors'] as Map;
                final allErrors = errors.entries
                    .map((e) {
                      final val = e.value;
                      return '${e.key}: ${val is List ? val.join(', ') : val}';
                    })
                    .join('\n');
                message = '$message\n$allErrors';
              }
            } else {
              // Show full raw response so we can debug
              message = response.body;
            }
          }
        } catch (_) {
          message = response.body;
        }
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> approveLoan(
    String token,
    int loanId,
  ) async {
    final url = Uri.parse('$baseUrl/loans/$loanId/approve');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to approve loan',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> rejectLoan(
    String token,
    int loanId,
    String reason,
  ) async {
    final url = Uri.parse('$baseUrl/loans/$loanId/reject');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'reason': reason}),
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to reject loan',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> confirmFuel(
    String token,
    int loanId,
    String qrToken, {
    double? litersDispensed,
  }) async {
    final url = Uri.parse('$baseUrl/loans/$loanId/confirm-fuel');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'qr_token': qrToken,
            if (litersDispensed != null) 'liters_dispensed': litersDispensed,
          }),
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        // Extract the real error message from the server response
        String message = 'Server error (${response.statusCode})';
        try {
          final body = jsonDecode(response.body);
          message = body['message'] ?? body['error'] ?? message;
        } catch (_) {
          message = response.body.isNotEmpty ? response.body : message;
        }
        throw Exception(message);
      }
    } on Exception {
      rethrow; // Don't double-wrap exceptions
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  static Future<List<dynamic>> getFuelStations(String token) async {
    final url = Uri.parse('$baseUrl/fuel-stations');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch fuel stations';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createBike(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/bikes');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to create bike';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'];
              if (errors is Map) {
                final firstError = errors.values.first;
                if (firstError is List && firstError.isNotEmpty) {
                  message = firstError.first.toString();
                }
              }
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
            }
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateBike(
    String token,
    int bikeId,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/bikes/$bikeId');
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update bike';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'];
              if (errors is Map) {
                final firstError = errors.values.first;
                if (firstError is List && firstError.isNotEmpty) {
                  message = firstError.first.toString();
                }
              }
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
            }
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createFuelStation(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/fuel-stations');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to create station';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateFuelStation(
    String token,
    int stationId,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/fuel-stations/$stationId');
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update station';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createStage(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/stages');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to create stage';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateStage(
    String token,
    int stageId,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/stages/$stageId');
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update stage';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getUsers(String token) async {
    final url = Uri.parse('$baseUrl/users');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        String message = 'Failed to fetch users';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createUser(
    String token,
    Map<String, dynamic> data, {
    dynamic profileImage,
    dynamic idImage,
  }) async {
    final url = Uri.parse('$baseUrl/users');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    data.forEach((key, value) {
      if (value != null) {
        if (value is List) {
          for (int i = 0; i < value.length; i++) {
            request.fields['$key[$i]'] = value[i].toString();
          }
        } else {
          request.fields[key] = value.toString();
        }
      }
    });

    if (profileImage != null) {
      request.files.add(
        await http.MultipartFile.fromPath('profile_photo', profileImage.path),
      );
    }

    if (idImage != null) {
      request.files.add(
        await http.MultipartFile.fromPath('national_id_photo', idImage.path),
      );
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to create user';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateUser(
    String token,
    int userId,
    Map<String, dynamic> data, {
    dynamic profileImage,
    dynamic idImage,
  }) async {
    // Laravel Multipart PUT workaround
    final url = Uri.parse('$baseUrl/users/$userId');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['_method'] = 'PUT';

    data.forEach((key, value) {
      if (value != null) {
        if (value is List) {
          for (int i = 0; i < value.length; i++) {
            request.fields['$key[$i]'] = value[i].toString();
          }
        } else {
          request.fields[key] = value.toString();
        }
      }
    });

    if (profileImage != null) {
      request.files.add(
        await http.MultipartFile.fromPath('profile_photo', profileImage.path),
      );
    }

    if (idImage != null) {
      request.files.add(
        await http.MultipartFile.fromPath('national_id_photo', idImage.path),
      );
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update user';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteUser(String token, int userId) async {
    final url = Uri.parse('$baseUrl/users/$userId');
    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to delete user',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> toggleUserStatus(
    String token,
    int userId,
  ) async {
    final url = Uri.parse('$baseUrl/users/$userId/toggle-status');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ??
              'Failed to toggle user status',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  // --- Role Methods ---

  static Future<List<dynamic>> getRoles(String token) async {
    final url = Uri.parse('$baseUrl/roles');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch roles');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createRole(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/roles');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data),
        ),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to create role',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateRole(
    String token,
    int roleId,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/roles/$roleId');
    try {
      final response = await _requestWithTimeout(
        () => http.put(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data),
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to update role',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteRole(String token, int roleId) async {
    final url = Uri.parse('$baseUrl/roles/$roleId');
    try {
      final response = await _requestWithTimeout(
        () => http.delete(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete role';
        try {
          final decoded = jsonDecode(response.body);
          message = decoded['message'] ?? message;
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  // --- Support / Message Methods ---

  static List<dynamic> _extractMessages(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] ?? decoded['messages'];
      if (data is List) return data;
      if (data is Map<String, dynamic> && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    }
    return [];
  }

  static Future<List<dynamic>> getSupportMessages(String token) async {
    final url = Uri.parse('$baseUrl/support/messages');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return _extractMessages(jsonDecode(response.body));
      } else {
        throw Exception(_errorMessageFromResponse(response, 'Failed to fetch messages'));
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getAdminSupportMessages(String token) async {
    final urls = [
      '$baseUrl/support/messages?all=1',
      '$baseUrl/support/messages?admin=1',
      '$baseUrl/admin/support/messages',
      '$baseUrl/support/messages/admin',
      '$baseUrl/support/messages',
    ].map(Uri.parse).toList();

    Exception? lastError;
    for (final url in urls) {
      try {
        final response = await _requestWithTimeout(
          () => http.get(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          ),
        );
        if (response.statusCode == 200) {
          return _extractMessages(jsonDecode(response.body));
        }
        lastError = Exception(
          _errorMessageFromResponse(response, 'Failed to fetch admin messages'),
        );
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
      }
    }
    throw lastError ?? Exception('Failed to fetch admin messages');
  }

  static Future<Map<String, dynamic>> sendSupportMessage(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/support/messages');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          jsonDecode(response.body)['message'] ?? 'Failed to send message',
        );
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> markMessageAsRead(String token, int messageId) async {
    final url = Uri.parse('$baseUrl/support/messages/$messageId/read');
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to mark message as read');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateProfile(
    String token,
    int userId,
    Map<String, dynamic> data,
  ) async {
    Future<http.Response> tryPut(Uri url) {
      return _requestWithTimeout(
        () => http.put(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data),
        ),
      );
    }

    // Try /me first (PATCH), fall back to /users/$userId (PUT)
    final meUrl = Uri.parse('$baseUrl/me');
    try {
      final patchRes = await _requestWithTimeout(
        () => http.patch(
          meUrl,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(data),
        ),
      );
      if (patchRes.statusCode == 200) return jsonDecode(patchRes.body);
    } catch (_) {}

    // Fallback: PUT to /users/$userId
    final userUrl = Uri.parse('$baseUrl/users/$userId');
    try {
      final putRes = await tryPut(userUrl);
      if (putRes.statusCode == 200) return jsonDecode(putRes.body);

      String message = 'Failed to update profile';
      try {
        final errorBody = jsonDecode(putRes.body);
        if (errorBody is Map && errorBody.containsKey('message')) {
          message = errorBody['message'];
        }
      } catch (_) {}
      throw Exception(message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  // ==================== PAYMENT METHODS ====================

  /// Get available payment methods
  static Future<List<dynamic>> getPaymentMethods(String token) async {
    final url = Uri.parse('$baseUrl/payments/methods');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return _extractList(decoded);
      } else {
        throw Exception('Failed to fetch payment methods');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  /// Get payment history for authenticated user
  static Future<Map<String, dynamic>> getPaymentHistory(
    String token, {
    int page = 1,
    int perPage = 20,
  }) async {
    final url = Uri.parse(
      '$baseUrl/payments/history?page=$page&per_page=$perPage',
    );
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch payment history');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  /// Get active loan for payment
  static Future<Map<String, dynamic>> getActiveLoanForPayment(
    String token,
  ) async {
    final url = Uri.parse('$baseUrl/payments/active-loan');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        } else {
          throw Exception(decoded['message'] ?? 'No active loan found');
        }
      } else if (response.statusCode == 404) {
        throw Exception('No active loan found');
      } else {
        throw Exception('Failed to fetch active loan');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  /// Initiate mobile money payment
  static Future<Map<String, dynamic>> initiatePayment({
    required String token,
    required int loanId,
    required double amount,
    required String phoneNumber,
    required int paymentMethodId,
  }) async {
    final url = Uri.parse('$baseUrl/payments/initiate');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'loan_id': loanId,
            'amount': amount,
            'phone_number': phoneNumber,
            'payment_method_id': paymentMethodId,
          }),
        ),
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return decoded;
      } else {
        // Extract error message
        String message = 'Failed to initiate payment';
        if (decoded is Map<String, dynamic>) {
          if (decoded.containsKey('message')) {
            message = decoded['message'];
          } else if (decoded.containsKey('errors')) {
            // Handle validation errors
            final errors = decoded['errors'];
            if (errors is Map) {
              message = errors.values.first.toString();
            }
          }
        }
        throw Exception(message);
      }
    } catch (e) {
      if (e is http.ClientException) {
        throw Exception('Failed to connect to server');
      }
      rethrow;
    }
  }

  /// Check payment status
  static Future<Map<String, dynamic>> checkPaymentStatus(
    String token,
    int paymentId,
  ) async {
    final url = Uri.parse('$baseUrl/payments/$paymentId/status');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        } else {
          throw Exception(
            decoded['message'] ?? 'Failed to check payment status',
          );
        }
      } else {
        throw Exception('Failed to check payment status');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getFuelTypes(String token) async {
    final url = Uri.parse('$baseUrl/fuel-stations/fuel-type-list');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch fuel types');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getFuelStationStaff(String token) async {
    final url = Uri.parse('$baseUrl/station-staff');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch fuel station staff');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> createStationStaff(
    String token,
    Map<String, dynamic> data, {
    dynamic profileImage,
  }) async {
    final url = Uri.parse('$baseUrl/station-staff');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    data.forEach((key, value) {
      if (value != null) request.fields[key] = value.toString();
    });

    if (profileImage != null) {
      try {
        request.files.add(
          await http.MultipartFile.fromPath('profile_photo', profileImage.path),
        );
      } catch (_) {}
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to register staff member';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            if (errorBody.containsKey('errors')) {
              final errors = errorBody['errors'] as Map;
              final firstError = errors.values.first;
              message = firstError is List ? firstError.first.toString() : firstError.toString();
            } else if (errorBody.containsKey('message')) {
              message = errorBody['message'];
            }
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> updateStationStaff(
    String token,
    int staffId,
    Map<String, dynamic> data, {
    dynamic profileImage,
  }) async {
    final url = Uri.parse('$baseUrl/station-staff/$staffId');
    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['_method'] = 'PUT';

    data.forEach((key, value) {
      if (value != null) request.fields[key] = value.toString();
    });

    if (profileImage != null) {
      try {
        request.files.add(
          await http.MultipartFile.fromPath('profile_photo', profileImage.path),
        );
      } catch (_) {}
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to update staff member';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> deleteStationStaff(String token, int staffId) async {
    final url = Uri.parse('$baseUrl/station-staff/$staffId');
    try {
      final response = await _requestWithTimeout(
        () => http.delete(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        String message = 'Failed to delete staff member';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getAllPayments(String token) async {
    final url = Uri.parse('$baseUrl/payments');
    try {
      final response = await _requestWithTimeout(
        () => http.get(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch payments');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<void> updateRiderLocation(
    String token,
    double lat,
    double lng,
  ) async {
    final url = Uri.parse('$baseUrl/riders/location');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'latitude': lat, 'longitude': lng}),
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to update rider location');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getRiderLocations(String token) async {
    final url = Uri.parse('$baseUrl/riders/locations');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch rider locations');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getStageMapData(String token) async {
    final url = Uri.parse('$baseUrl/map/stages');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch stage locations');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getFuelStationMapData(String token) async {
    final url = Uri.parse('$baseUrl/map/fuel-stations');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) {
        return _extractList(jsonDecode(response.body));
      } else {
        throw Exception('Failed to fetch fuel station locations');
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getLoansForPayment(String token, {String search = ''}) async {
    final url = Uri.parse('$baseUrl/payments/loans-for-payment?search=${Uri.encodeComponent(search)}');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) return _extractList(jsonDecode(response.body));
      throw Exception('Failed to fetch loans');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  /// Get fueled/active loans for station payment
  static Future<List<dynamic>> getFueledLoans(String token) async {
    final url = Uri.parse('$baseUrl/loans/fueled');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) return _extractList(jsonDecode(response.body));
      throw Exception('Failed to fetch fueled loans');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  /// Record payment to a fuel station for a fueled loan
  static Future<Map<String, dynamic>> payFuelStation({
    required String token,
    required int loanId,
    required int stationId,
    required double amount,
    String? notes,
  }) async {
    final url = Uri.parse('$baseUrl/payments/pay-station');
    try {
      final response = await _requestWithTimeout(
        () => http.post(url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'loan_id': loanId,
              'station_id': stationId,
              'amount': amount,
              if (notes != null && notes.isNotEmpty) 'notes': notes,
            })),
      );
      if (response.statusCode == 201) return jsonDecode(response.body);
      String message = 'Failed to record station payment';
      try {
        final err = jsonDecode(response.body);
        message = err['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> adminRecordPayment(
    String token, {
    required int loanId,
    required double amount,
    required int paymentMethodId,
    String? notes,
  }) async {
    final url = Uri.parse('$baseUrl/payments/admin-record');
    try {
      final response = await _requestWithTimeout(
        () => http.post(url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'loan_id': loanId,
              'amount': amount,
              'payment_method_id': paymentMethodId,
              if (notes != null && notes.isNotEmpty) 'notes': notes,
            })),
      );
      if (response.statusCode == 201) return jsonDecode(response.body);
      String message = 'Failed to record payment';
      try {
        final err = jsonDecode(response.body);
        message = err['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> getGrantableUsers(String token) async {
    final url = Uri.parse('$baseUrl/users/grantable');
    try {
      final response = await _requestWithTimeout(
        () => http.get(url, headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        }),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      throw Exception('Failed to fetch grantable users');
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> grantSystemAccess(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/users/grant-access');
    try {
      final response = await _requestWithTimeout(
        () => http.post(url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(data)),
      );
      if (response.statusCode == 201) return jsonDecode(response.body);
      String message = 'Failed to grant access';
      try {
        final err = jsonDecode(response.body);
        message = err['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Failed to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>> disburseLoan(
    String token,
    int loanId,
  ) async {
    final url = Uri.parse('$baseUrl/loans/$loanId/disburse');
    try {
      final response = await _requestWithTimeout(
        () => http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        String message = 'Failed to disburse loan';
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map && errorBody.containsKey('message')) {
            message = errorBody['message'];
          }
        } catch (_) {}
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }
}
