import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/growing_space.dart';
import '../../domain/entities/growing_space_input.dart';
import '../../domain/entities/location_option.dart';
import '../../domain/repositories/garden_setup_repository.dart';

class GardenSetupProvider extends ChangeNotifier {
  final GardenSetupRepository _repository;

  GardenSetupProvider(this._repository);
  bool _disposed = false;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _locationSearchRequestId++;
    super.dispose();
  }

  // Data states
  List<GrowingSpace> _spaces = [];
  GrowingSpace? _selectedSpace;
  List<LocationOption> _locationResults = [];

  // Loading states
  bool _isLoading = false;
  bool _isLoadingDetail = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isSearchingLocations = false;

  // Error states
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = {};

  // Prevent outdated location search results from replacing newer ones.
  int _locationSearchRequestId = 0;

  // Getters
  List<GrowingSpace> get spaces => List.unmodifiable(_spaces);
  GrowingSpace? get selectedSpace => _selectedSpace;
  List<LocationOption> get locationResults =>
      List.unmodifiable(_locationResults);

  bool get isLoading => _isLoading;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isSaving => _isSaving;
  bool get isDeleting => _isDeleting;
  bool get isSearchingLocations => _isSearchingLocations;

  bool get hasSpaces => _spaces.isNotEmpty;
  bool get hasError => _errorMessage != null;

  String? get errorMessage => _errorMessage;
  Map<String, List<String>> get fieldErrors => Map.unmodifiable(_fieldErrors);

  // GET: Retrieve all growing spaces.
  Future<void> fetchSpaces() async {
    _isLoading = true;
    _clearErrors();
    _notify();

    try {
      _spaces = await _repository.getGrowingSpaces();
    } catch (error) {
      _handleError(error);
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // GET: Retrieve one growing space.
  Future<GrowingSpace?> fetchSpaceDetail(int id) async {
    _isLoadingDetail = true;
    _selectedSpace = null;
    _clearErrors();
    _notify();

    try {
      _selectedSpace = await _repository.getGrowingSpace(id);
      return _selectedSpace;
    } catch (error) {
      _handleError(error);
      return null;
    } finally {
      _isLoadingDetail = false;
      _notify();
    }
  }

  // POST: Create a growing space.
  Future<GrowingSpace?> createSpace(GrowingSpaceInput input) async {
    _isSaving = true;
    _clearErrors();
    _notify();

    try {
      final createdSpace = await _repository.createGrowingSpace(input);

      _spaces = [..._spaces, createdSpace];
      _selectedSpace = createdSpace;

      return createdSpace;
    } catch (error) {
      _handleError(error);
      return null;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  // PATCH: Update an existing growing space.
  Future<GrowingSpace?> updateSpace(int id, GrowingSpaceInput input) async {
    _isSaving = true;
    _clearErrors();
    _notify();

    try {
      final updatedSpace = await _repository.updateGrowingSpace(id, input);

      final index = _spaces.indexWhere((space) => space.id == id);

      if (index != -1) {
        final updatedSpaces = [..._spaces];
        updatedSpaces[index] = updatedSpace;
        _spaces = updatedSpaces;
      } else {
        _spaces = [..._spaces, updatedSpace];
      }

      _selectedSpace = updatedSpace;

      return updatedSpace;
    } catch (error) {
      _handleError(error);
      return null;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  // DELETE: Remove a growing space.
  Future<bool> deleteSpace(int id) async {
    _isDeleting = true;
    _clearErrors();
    _notify();

    try {
      await _repository.deleteGrowingSpace(id);

      _spaces = _spaces.where((space) => space.id != id).toList();

      if (_selectedSpace?.id == id) {
        _selectedSpace = null;
      }

      return true;
    } catch (error) {
      _handleError(error);
      return false;
    } finally {
      _isDeleting = false;
      _notify();
    }
  }

  // GET: Search locations.
  Future<void> searchLocations(String query) async {
    final keyword = query.trim();
    final requestId = ++_locationSearchRequestId;

    if (keyword.length < 2) {
      _locationResults = [];
      _isSearchingLocations = false;
      _notify();
      return;
    }

    _isSearchingLocations = true;
    _clearErrors();
    _notify();

    try {
      final results = await _repository.searchLocations(keyword);

      // Ignore results from an older search request.
      if (requestId != _locationSearchRequestId) return;

      _locationResults = results;
    } catch (error) {
      if (requestId != _locationSearchRequestId) return;

      _handleError(error);
    } finally {
      if (requestId == _locationSearchRequestId) {
        _isSearchingLocations = false;
        _notify();
      }
    }
  }

  // Clear location search.
  void clearLocationSearch() {
    _locationSearchRequestId++;
    _locationResults = [];
    _isSearchingLocations = false;
    _notify();
  }

  // Clear selected space.
  void clearSelectedSpace() {
    _selectedSpace = null;
    _notify();
  }

  // Clear errors.
  void clearError() {
    _clearErrors();
    _notify();
  }

  void clearFieldErrors() {
    _fieldErrors = {};
    _notify();
  }

  void _clearErrors() {
    _errorMessage = null;
    _fieldErrors = {};
  }

  // Handle Django REST Framework errors.
  void _handleError(Object error) {
    if (error is ApiException) {
      _errorMessage = error.message;
      _fieldErrors = error.fieldErrors;
    } else {
      _errorMessage = 'Terjadi kesalahan yang tidak terduga.';
    }
  }
}
