import 'package:flutter/foundation.dart';

import '../models/warranty.dart';
import '../repositories/warranty_repository.dart';

/// The single source of truth for the warranties shown in the app.
///
/// The list, detail and form screens all read from and write through this
/// store. The local list only changes after the server has accepted the
/// change, and every change ends with notifyListeners().
class WarrantyStore extends ChangeNotifier {
  WarrantyStore(this._repository) {
    load();
  }

  final WarrantyRepository _repository;
  List<Warranty> _warranties = [];

  /// The latest full load. The list screen gives this to its FutureBuilder.
  late Future<void> loadRequest;

  List<Warranty> get warranties => List.unmodifiable(_warranties);

  Warranty? findById(int id) {
    for (final warranty in _warranties) {
      if (warranty.id == id) return warranty;
    }
    return null;
  }

  /// Starts a full load. Used at startup and by the Retry button.
  void load() {
    loadRequest = refresh();
    // The FutureBuilder shows the error, so it is not an unhandled one.
    loadRequest.ignore();
    notifyListeners();
  }

  /// Reads the list again while the current one stays on screen.
  Future<void> refresh() async {
    _warranties = await _repository.fetchAll();
    notifyListeners();
  }

  /// Reads one warranty again, so its detail screen shows the saved version.
  Future<void> refreshOne(int id) async {
    try {
      _replace(await _repository.fetchOne(id));
    } on RepositoryException catch (error) {
      if (error.isNotFound) _remove(id);
      rethrow;
    }
  }

  Future<void> create(Warranty newWarranty) async {
    final savedWarranty = await _repository.create(newWarranty);
    _warranties = [..._warranties, savedWarranty];
    notifyListeners();
  }

  Future<void> update(Warranty changedWarranty) async {
    _replace(await _repository.update(changedWarranty));
  }

  Future<void> delete(int id) async {
    try {
      await _repository.delete(id);
    } on RepositoryException catch (error) {
      // Already gone from the server, so only the local copy is left.
      if (!error.isNotFound) rethrow;
    }
    _remove(id);
  }

  void _replace(Warranty savedWarranty) {
    _warranties = [
      for (final warranty in _warranties)
        warranty.id == savedWarranty.id ? savedWarranty : warranty,
    ];
    notifyListeners();
  }

  void _remove(int id) {
    _warranties = [
      for (final warranty in _warranties)
        if (warranty.id != id) warranty,
    ];
    notifyListeners();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }
}
